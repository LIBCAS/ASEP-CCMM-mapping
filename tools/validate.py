#!/usr/bin/env python3
"""Validate the ASEP examples and compare the converted records with their sources."""
import argparse
from pathlib import Path
import xml.etree.ElementTree as ET

import xmlschema

DC = "http://datacite.org/schema/kernel-4"
ASEP = DC + "e"
CCMM = "https://schema.ccmm.cz/research-data/2.0"
NS = {"d": DC, "c": CCMM}
ROOT = Path(__file__).resolve().parents[1]
ROLES = "https://vocabs.ccmm.cz/registry/codelist/AgentRole/"
TYPES = "http://purl.org/coar/resource_type/"
STATUS = "http://purl.org/coar/access_right/"
RELATIONS = "https://vocabs.ccmm.cz/registry/codelist/RelationType/"


def equal(label, actual, expected):
    if actual != expected:
        raise ValueError(f"{label}: expected {expected!r}, found {actual!r}")


def source_xml(path):
    root = ET.parse(path).getroot()
    for element in root.iter():
        if element.tag.startswith(f"{{{ASEP}}}"):
            element.tag = f"{{{DC}}}" + element.tag.split("}", 1)[1]
    return root


def read_text(node, path):
    return node.findtext(path, namespaces=NS)


def texts(node, path):
    return [child.text for child in node.findall(path, NS)]


def verify(source, result, record):
    creators = [
        agent for agent in result.findall("c:qualified_attribution", NS)
        if read_text(agent, "c:role/c:iri") == ROLES + "Creator"
    ]
    equal("creators/order", [read_text(agent, "c:attributed_agent/*/c:name") for agent in creators],
          texts(source, "d:creators/d:creator/d:creatorName"))
    for source_creator, attribution in zip(source.findall("d:creators/d:creator", NS), creators):
        agent = attribution.find("c:attributed_agent/*", NS)
        equal("creator identifier count", len(agent.findall("c:identifier", NS)),
              len(source_creator.findall("d:nameIdentifier", NS)))
        equal("affiliations/order", texts(agent, "c:affiliation/c:name"), texts(source_creator, "d:affiliation"))

    doi = read_text(source, "d:identifier")
    equal("dataset IRI", read_text(result, "c:iri"), "https://doi.org/" + doi)
    equal("repository IRI", read_text(result, "c:metadata_identification/c:original_repository/c:iri"),
          "https://asep.lib.cas.cz/")
    equal("metadata role", read_text(result, "c:metadata_identification/c:qualified_attribution/c:role/c:iri"),
          ROLES + "Contributor/DataManager")
    equal("dataset access", read_text(result, "c:access_rights/c:iri"), STATUS + record.attrib["access"])
    title = next(
        item for item in source.findall("d:titles/d:title", NS) if "titleType" not in item.attrib
    )
    equal("main title", read_text(result, "c:title"), title.text)
    equal("resource type", read_text(result, "c:resource_type/c:iri"),
          TYPES + {"Dataset": "c_ddb1", "Image": "c_ecc8"}[source.find("d:resourceType", NS).attrib["resourceTypeGeneral"]])
    equal("alternate titles", texts(result, "c:alternate_title/c:title"),
          [item.text for item in source.findall("d:titles/d:title", NS) if item is not title])

    issue = read_text(source, "d:dates/d:date[@dateType='Issued']")
    year = read_text(source, "d:publicationYear")
    equal("issue date", read_text(result, "c:time_reference/c:temporal_representation/c:time_instant/c:date"), issue)
    equal("CCMM publication year", read_text(result, "c:publication_year"), issue[:4])
    abstracts = texts(source, "d:descriptions/d:description")
    descriptions = texts(result, "c:description/c:description_text")
    equal("descriptions/order", descriptions[:len(abstracts)], abstracts)
    if year != issue[:4]:
        equal("original year retained", f"DataCite publicationYear: {year}." in descriptions[-1], True)

    subjects = source.findall("d:subjects/d:subject", NS)
    equal("keywords/order", texts(result, "c:keyword"),
          [item.text for item in subjects if not item.get("subjectScheme")])
    equal("controlled subject count", len(result.findall("c:subject", NS)),
          len([item for item in subjects if item.get("subjectScheme")]))
    equal("locations", texts(result, "c:location/c:label"), texts(source, "d:geoLocations/d:geoLocation/d:geoLocationPlace"))
    equal("funding/order", texts(result, "c:funding_reference/c:local_identifier"),
          texts(source, "d:fundingReferences/d:fundingReference/d:awardNumber"))
    equal("funder IDs/order", texts(result, "c:funding_reference/c:funder/c:organization/c:identifier/c:iri"),
          texts(source, "d:fundingReferences/d:fundingReference/d:funderIdentifier"))
    related = source.findall("d:relatedIdentifiers/d:relatedIdentifier", NS)
    equal("related URLs/order", texts(result, "c:related_resource/c:resource_url"), [node.text for node in related])
    equal("relation types/order", texts(result, "c:related_resource/c:resource_relation_type/c:iri"),
          [RELATIONS + node.attrib["relationType"] for node in related])

    files = result.findall("c:distribution/c:distribution_downloadable_file", NS)
    equal("distribution count", len(files), len(record))
    equal("rounded source sizes/order", [item.attrib["display-size"] for item in record], texts(source, "d:sizes/d:size"))
    licence = source.find("d:rightsList/d:rights", NS).attrib["rightsURI"]
    for file, evidence in zip(files, record):
        equal("file title", read_text(file, "c:title"), evidence.attrib["title"])
        equal("file landing page", read_text(file, "c:access_url"), record.attrib["landing"])
        equal("file download URL", read_text(file, "c:download_url/c:iri"), evidence.attrib["url"])
        equal("file bytes", read_text(file, "c:byte_size"), evidence.attrib["bytes"])
        equal("licence", read_text(file, "c:licence/c:iri"), licence)
    return doi, len(creators), len(files), year, issue[:4]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--ccmm-schema", type=Path, required=True, help="CCMM v2.0.0 dataset/schema.xsd")
    parser.add_argument("--datacite-schema", type=Path, help="DataCite 4.7 metadata.xsd")
    parser.add_argument("--results", type=Path, default=ROOT / "examples/ccmm")
    parser.add_argument("--uri-map", action="append", default=[], metavar="URL=PATH",
                        help="Resolve an imported XSD to an unmodified local copy. Repeat as needed.")
    args = parser.parse_args()
    uri_map = {url: str(Path(path).resolve()) for url, path in (item.split("=", 1) for item in args.uri_map)}
    ccmm = xmlschema.XMLSchema11(args.ccmm_schema, uri_mapper=uri_map)
    datacite = xmlschema.XMLSchema10(args.datacite_schema) if args.datacite_schema else None
    evidence = {item.attrib["doi"]: item for item in ET.parse(ROOT / "config/distributions.xml").getroot()}
    sources = sorted((ROOT / "examples/datacite").glob("*.xml"))
    equal("output files", sorted(path.name for path in args.results.glob("*.xml")), [path.name for path in sources])

    print("XML\tDOI\tAutoři\tDistribuce\tRok DataCite\tRok CCMM\tDataCite 4.7 po normalizaci\tCCMM 2.0.0 XSD 1.1")
    failed = []
    for path in sources:
        try:
            source = source_xml(path)
            if datacite:
                datacite.validate(source, use_location_hints=False)
            result = ET.parse(args.results / path.name).getroot()
            ccmm.validate(result, use_location_hints=False)
            row = verify(source, result, evidence[read_text(source, "d:identifier")])
            print(path.name, *row, "OK" if datacite else "neověřeno", "OK", sep="\t")
        except (ValueError, KeyError, ET.ParseError, xmlschema.XMLSchemaException) as error:
            failed.append(f"{path.name}: {error}")
    if failed:
        parser.exit(1, "\n".join(failed) + "\n")


if __name__ == "__main__":
    main()
