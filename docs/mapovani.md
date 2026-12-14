# Mapování ASEP DataCite do CCMM 2.0.0

Ve sloupci DataCite jsou cesty relativní k `resource`. Cesty CCMM jsou relativní k `dataset`. Profil používá strukturu XSD 1.1 vydání CCMM 2.0.0 a pravidla NTK jako podklad pro přiřazení entit. Pro detaily ASEP má vlastní implementaci v XSLT.

## Přehled mapování

| DataCite ASEP nebo podklad | CCMM | Pravidlo |
|---|---|---|
| `identifier[@identifierType='DOI']` | `iri`, `identifier` | Hodnota DOI bez resolveru, IRI v podobě `https://doi.org/<DOI>`. |
| `alternateIdentifiers/alternateIdentifier` | `identifier` | U Handle se uloží samostatná hodnota, resolver IRI a schéma Handle. Handle je současně vstupem pro vyhledání stránky ASEP. |
| `titles/title`, `@titleType`, `@xml:lang` | `title`, `alternate_title` | Hlavní název je první název bez typu. Prostý `dataset/title` ve schématu nemá atribut `xml:lang`. U alternativních názvů se zachová jazyk nebo se při absenci použije `und`. Typ vychází z číselníku Alternate Title. |
| `creators/creator`, `creatorName`, `givenName`, `familyName` | `qualified_attribution/attributed_agent` | Pořadí autorů zůstává stejné. Osoba nebo organizace podle typu jména, role `AgentRole/Creator`. |
| `nameIdentifier`, `affiliation` a atributy identifikátoru | `person/identifier`, `person/affiliation` | ORCID a ROR mají kanonické resolver IRI a samostatnou hodnotu. Identifikátory Web of Science a Scopus typu `Other` zůstávají plnými URL. Afiliační jména zůstávají u příslušného autora. |
| `publisher=ASEP Repository` a profil ASEP | `qualified_attribution`, `metadata_identification/original_repository` | ASEP se zapíše jako repozitář. Jeho provozovatel Knihovna AV ČR, v. v. i. je v tomto profilu agentem s rolí Publisher pro dataset i repozitář a s rolí DataManager pro výsledný metadatový záznam. DataCite export samostatného správce metadat neuvádí. |
| Datum vytvoření výsledného CCMM záznamu | `metadata_identification/date_updated` | Povinný parametr `metadata-date`. U dodaných výstupů má hodnotu `2026-12-14`. Vyjadřuje datum vytvoření této verze metadat. |
| `publicationYear`, `dates/date[@dateType='Issued']` | `publication_year`, `time_reference` | Model CCMM požaduje shodu roku vydání s datem typu Issued. U `example_08.xml` a `example_09.xml` se používá rok 2025 podle data Issued. Hodnota 2026 z původního `publicationYear` je zachována v popisu typu TechnicalInfo i ve validačním přehledu. |
| `version` | `version` | Hodnota se přenese beze změny. |
| `resourceType/@resourceTypeGeneral` | `resource_type` | DataCite Dataset → COAR dataset `c_ddb1`. DataCite Image → COAR still image `c_ecc8` podle tabulky NTK a charakteru záznamu `asep_example07.xml`. Kořen zůstává `dataset`. |
| `language` | `primary_language` | DataCite `cs` → EU Languages `CES`, `en` → `ENG`. |
| Volné `subjects/subject` | `keyword` | Prázdné `valueURI` se ignoruje. Neuvedený jazyk dostane kód `und`. |
| `subject[@subjectScheme='Fields of Science and Technology (FOS)']` | `subject` | Použije se konkrétní kód a IRI číselníku CCMM Subject Category. Převody šesti zdrojových hodnot jsou níže. |
| `descriptions/description` | `description` | Přenese se celý text, jazyk a pojem z CCMM Description Type. |
| `geoLocations/geoLocation/geoLocationPlace` | `location/label`, `location/relation_type` | Text `CZ, Praha` zůstává beze změny. Použije se obecný typ vazby `Other`, protože export přesný vztah k místu neuvádí. |
| `fundingReferences/fundingReference` | `funding_reference` | Číslo grantu/RVO jako `local_identifier`, název jen pokud je uveden. Poskytovatel financování má jméno a případný identifikátor organizace. |
| `relatedIdentifiers/relatedIdentifier` | `related_resource` | Identifikátor, jeho URL a zachovaný směr vztahu podle číselníku CCMM. V datech se vyskytují `IsDocumentedBy`, `IsNewVersionOf` a `IsPreviousVersionOf`. |
| `rightsList/rights` typu SPDX | `distribution/distribution_downloadable_file/licence` | IRI a popisek licence se přebírají z DataCite. U všech 18 souborů profil použije licenci záznamu, protože samostatné licence souborů export neposkytuje. Původní SPDX atributy lze dohledat ve vstupním XML. |
| Stránka záznamu ASEP, HTTP `HEAD`, `sizes/size` | `access_rights`, `distribution/distribution_downloadable_file` | Jedna distribuce pro každý zveřejněný soubor. `access_url` je stabilní Handle na stránku záznamu, `download_url` je odkaz ASEP na soubor, `byte_size` je přesné `Content-Length`. Seznam i pořadí zobrazovaných zaokrouhlených velikostí se kontrolují proti XML. Otevřený přístup `c_abf2` je podložen stavem „povolen“ na stránce a veřejnou odpovědí na `HEAD`. |
| Přípona souboru a HTTP `Content-Type` | `format`, `media_type` | Formát používá EU File Type. Typ média používá IANA, bez parametrů HTTP hlavičky. ASEP hodnotu `application/x-zip-compressed` převádí profil na `application/zip`. |

### Převod FOS

| Zdrojové označení bez prefixu FOS | Kód CCMM | Úroveň |
|---|---|---|
| Physical sciences | 10300 | Obor |
| Biological sciences | 10600 | Obor |
| Civil engineering | 20100 | Obor. Jemnější pojem 20101 se stejným popiskem se nepoužívá. |
| Agriculture, Forestry, and Fisheries | 40100 | Obor |
| History and Archaeology | 60100 | Obor |
| Languages and Literature | 60200 | Obor |

## Podklady a hranice profilu

- Podklady v `config/distributions.xml` byly ověřeny dne **2026-12-14** na veřejných stránkách ASEP, které jsou dostupné z Handle uvedených v původních XML. Adresy souborů a jejich názvy vycházejí z tabulky distribucí na stránce. Ze serveru byly načteny HTTP hlavičky ke zjištění velikosti a typu média.
- Profil pokrývá typy, jazyky a obory z dodaných exportů. Další pojmy je třeba přidat do konfigurační tabulky ve shodě s jejich slovníkem. Například samostatná pole `contributors`, `formats`, `relatedItems`, intervalová data a geometrie vyžadují rozšíření profilové transformace. Neočekávaná pole na úrovni `resource`, neznámé pojmy a chybějící či nekonzistentní podklady k distribucím převod zastaví.
- Vstupy používají nestandardní jmenný prostor `kernel-4e`, i když deklarace `xsi:schemaLocation` odkazuje na `kernel-4`. Všech deset vstupů prošlo validací DataCite 4.7 po změně jmenného prostoru v paměti. Původní XML v balíčku jsou uložena v dodané podobě.
- Výstupy byly ověřeny proti XSD 1.1 CCMM `v2.0.0` a porovnány se vstupy. Atribuce k rolím, shoda let, vztahy a metadata distribucí mají vlastní kontroly i mimo XSD. Výsledky po záznamech jsou v [overeni.tsv](overeni.tsv).

## Referenční zdroje

- NTK, struktura CCMM 2.0.0 a XSD. [Vydání v2.0.0, revize 45df2d2](https://github.com/techlib/CCMM/tree/v2.0.0) · [Schéma datasetu](https://model.ccmm.cz/research-data/dataset/schema.xsd)
- NTK, obousměrná mapování. Pro pravidla a typy zdrojů byla použita revize 7c060f8. [CCMM-DataCite-mappings](https://github.com/techlib/CCMM-DataCite-mappings/tree/7c060f80435e4dc8d81aef047f0e9785986e9102)
- NTK, řízené slovníky CCMM. Vybraná IRI a popisky z CSV v revizi 87527cf jsou přeneseny do `config/vocabularies.xml` pod CC BY 4.0. Tabulka je výběr a změna formátu zdrojových dat doplněná o mapování tohoto profilu. [Řízené slovníky](https://www.ccmm.cz/rizene-slovniky/) · [Zdrojové CSV](https://github.com/techlib/CCMM-controlled-vocab/tree/87527cf82c40544f926ea904cd00a9f0850a0b09) · [Licence zdrojových slovníků](https://github.com/techlib/CCMM-controlled-vocab/blob/87527cf82c40544f926ea904cd00a9f0850a0b09/LICENSE.md)
- Použité externí autority. [Přístupová práva COAR](https://vocabularies.coar-repositories.org/access_rights/) · [Typy zdrojů COAR](https://vocabularies.coar-repositories.org/resource_types/) · [EU Languages](https://op.europa.eu/en/web/eu-vocabularies/dataset/-/resource?uri=http://publications.europa.eu/resource/dataset/language) · [EU File Type](http://publications.europa.eu/resource/dataset/file-type) · [IANA Media Types](https://www.iana.org/assignments/media-types/media-types.xhtml)
- Knihovna AV ČR, popis a provoz repozitáře ASEP. [Datový repozitář ASEP](https://asep-portal.lib.cas.cz/uvod-do-asep/datovy-repozitar/)
- DataCite Metadata Schema 4.7. [Dokumentace](https://datacite-metadata-schema.readthedocs.io/en/4.7/) · [XSD](https://schema.datacite.org/meta/kernel-4.7/metadata.xsd)
