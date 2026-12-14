<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet version="3.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:xs="http://www.w3.org/2001/XMLSchema"
    xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
    xmlns:a="urn:asep:ccmm:transform"
    xmlns:c="https://schema.ccmm.cz/research-data/2.0"
    xmlns:dc="http://datacite.org/schema/kernel-4"
    xmlns="https://schema.ccmm.cz/research-data/2.0"
    exclude-result-prefixes="#all">

  <xsl:output method="xml" encoding="UTF-8" indent="yes"/>
  <xsl:param name="metadata-date" as="xs:string" required="yes"/>
  <xsl:param name="distributions-uri" as="xs:string" select="'config/distributions.xml'"/>
  <xsl:variable name="vocab" select="doc('config/vocabularies.xml')/vocabularies"/>
  <xsl:variable name="dist" select="doc(resolve-uri($distributions-uri, static-base-uri()))/records"/>
  <xsl:variable name="repo" select="'https://asep.lib.cas.cz/'"/>
  <xsl:variable name="operator" select="'Knihovna AV ČR, v. v. i.'"/>
  <xsl:variable name="file-types" select="'http://publications.europa.eu/resource/authority/file-type/'"/>

  <!-- Normalize only the namespace used by the ASEP exporter. -->
  <xsl:mode name="normalize" on-no-match="shallow-copy"/>
  <xsl:template match="Q{http://datacite.org/schema/kernel-4e}*" mode="normalize">
    <xsl:element name="dc:{local-name()}">
      <xsl:apply-templates select="@* | node()" mode="#current"/>
    </xsl:element>
  </xsl:template>

  <xsl:function name="a:concept" as="element(concept)">
    <xsl:param name="list" as="xs:string"/>
    <xsl:param name="code" as="xs:string"/>
    <xsl:sequence select="($vocab/list[@id = $list]/concept[@code = $code],
      error(QName('urn:asep:ccmm:transform', 'UNKNOWN_CONCEPT'), concat($list, '/', $code)))[1]"/>
  </xsl:function>

  <xsl:function name="a:lang" as="xs:string">
    <xsl:param name="node" as="element()"/>
    <xsl:sequence select="($node/@xml:lang[normalize-space()], 'und')[1]"/>
  </xsl:function>

  <xsl:template name="concept">
    <xsl:param name="entry" as="element(concept)" required="yes"/>
    <iri><xsl:value-of select="$entry/@iri"/></iri>
    <xsl:if test="$entry/@cs"><label xml:lang="cs"><xsl:value-of select="$entry/@cs"/></label></xsl:if>
    <label xml:lang="en"><xsl:value-of select="$entry/@en"/></label>
  </xsl:template>

  <xsl:function name="a:id" as="element(c:identifier)">
    <xsl:param name="input" as="xs:string"/>
    <xsl:param name="scheme" as="xs:string"/>
    <xsl:param name="scheme-iri" as="xs:string?"/>
    <xsl:variable name="raw" select="normalize-space($input)"/>
    <xsl:variable name="type" select="upper-case($scheme)"/>
    <xsl:variable name="base" select="map {
      'DOI':'https://doi.org/', 'HANDLE':'https://hdl.handle.net/',
      'ROR':'https://ror.org/', 'ORCID':'https://orcid.org/'
    }($type)"/>
    <xsl:variable name="url" select="matches($raw, '^https?://')"/>
    <xsl:variable name="value" select="if ($base and $url)
      then replace($raw, '^https?://[^/]+/', '') else $raw"/>
    <xsl:variable name="registry" select="($base, $scheme-iri[normalize-space()],
      if (starts-with($raw, 'https://www.webofscience.com/wos/author/record/'))
      then 'https://www.webofscience.com/wos/author/'
      else if (starts-with($raw, 'https://www.scopus.com/authid/'))
      then 'https://www.scopus.com/'
      else 'https://www.rfc-editor.org/rfc/rfc3986')[1]"/>
    <identifier>
      <xsl:if test="$base or $url">
        <iri><xsl:value-of select="if ($base) then concat($base, $value) else $raw"/></iri>
      </xsl:if>
      <value><xsl:value-of select="$value"/></value>
      <scheme>
        <iri><xsl:value-of select="$registry"/></iri>
        <label xml:lang="und"><xsl:value-of select="$scheme"/></label>
        <notation><xsl:value-of select="$scheme"/></notation>
      </scheme>
    </identifier>
  </xsl:function>

  <xsl:template name="operator-attribution">
    <xsl:param name="role" as="xs:string" required="yes"/>
    <qualified_attribution>
      <attributed_agent>
        <organization>
          <iri>https://www.lib.cas.cz/</iri>
          <name><xsl:value-of select="$operator"/></name>
        </organization>
      </attributed_agent>
      <role>
        <xsl:call-template name="concept">
          <xsl:with-param name="entry" select="a:concept('AgentRole', $role)"/>
        </xsl:call-template>
      </role>
    </qualified_attribution>
  </xsl:template>

  <xsl:template match="/">
    <xsl:variable name="resource" as="element()">
      <xsl:apply-templates select="/*" mode="normalize"/>
    </xsl:variable>
    <xsl:if test="not($resource/self::dc:resource)">
      <xsl:message terminate="yes">Očekáván kořen resource v DataCite kernel-4 nebo ASEP kernel-4e.</xsl:message>
    </xsl:if>
    <xsl:apply-templates select="$resource"/>
  </xsl:template>

  <xsl:template match="dc:resource">
    <xsl:variable name="id" select="a:id(dc:identifier, 'DOI', ())"/>
    <xsl:variable name="supplement" select="$dist/record[@doi = $id/*:value]"/>
    <xsl:variable name="handle" select="dc:alternateIdentifiers/dc:alternateIdentifier[@alternateIdentifierType = 'Handle']"/>
    <xsl:variable name="title" select="dc:titles/dc:title[not(@titleType)][1]"/>
    <xsl:variable name="issued" select="normalize-space(dc:dates/dc:date[@dateType = 'Issued'][1])"/>
    <xsl:variable name="source-year" select="normalize-space(dc:publicationYear)"/>
    <xsl:variable name="licence" select="dc:rightsList/dc:rights[@rightsIdentifierScheme = 'SPDX'][normalize-space(@rightsURI)]"/>
    <xsl:variable name="unsupported" select="*[not(self::dc:identifier or self::dc:creators
      or self::dc:titles or self::dc:publisher or self::dc:publicationYear or self::dc:resourceType
      or self::dc:subjects or self::dc:dates or self::dc:language or self::dc:version
      or self::dc:alternateIdentifiers or self::dc:relatedIdentifiers or self::dc:descriptions
      or self::dc:sizes or self::dc:rightsList or self::dc:geoLocations or self::dc:fundingReferences)]"/>
    <xsl:if test="$unsupported">
      <xsl:message terminate="yes" select="concat('Nepodporované zdrojové pole: ',
        string-join($unsupported/local-name(), ', '))"/>
    </xsl:if>
    <xsl:if test="not(dc:identifier/@identifierType = 'DOI') or not(matches($id/*:value, '^10\.57680/asep\.\d+$'))
                  or count($supplement) ne 1 or count($handle) ne 1
                  or normalize-space($handle) ne $supplement/@landing
                  or not($metadata-date castable as xs:date)
                  or not($issued castable as xs:date) or not($source-year castable as xs:gYear)
                  or not(normalize-space($title)) or not(dc:creators/dc:creator)
                  or not(dc:publisher = 'ASEP Repository')
                  or count(dc:rightsList/dc:rights) ne 1 or count($licence) ne 1
                  or not($supplement/file) or not(deep-equal(
                    dc:sizes/dc:size ! normalize-space(.), $supplement/file/@display-size ! string(.)))">
      <xsl:message terminate="yes" select="concat('Chybí očekávaná data ASEP nebo nesouhlasí podklad distribucí: ', $id/*:value)"/>
    </xsl:if>
    <xsl:variable name="issued-year" select="substring($issued, 1, 4)"/>
    <dataset xsi:schemaLocation="https://schema.ccmm.cz/research-data/2.0 https://model.ccmm.cz/research-data/dataset/schema.xsd">
      <iri><xsl:value-of select="$id/*:iri"/></iri>
      <metadata_identification>
        <xsl:call-template name="operator-attribution">
          <xsl:with-param name="role" select="'DataManager'"/>
        </xsl:call-template>
        <date_updated><xsl:value-of select="$metadata-date"/></date_updated>
        <conforms_to_standard>
          <iri>https://schema.ccmm.cz/research-data/2.0.0</iri>
          <label xml:lang="en">Czech Core Metadata Model for Research Data 2.0.0</label>
        </conforms_to_standard>
        <original_repository>
          <iri><xsl:value-of select="$repo"/></iri>
          <label xml:lang="en">ASEP Repository</label>
          <description xml:lang="cs">Datový repozitář ASEP Akademie věd České republiky.</description>
          <xsl:call-template name="operator-attribution">
            <xsl:with-param name="role" select="'Publisher'"/>
          </xsl:call-template>
        </original_repository>
      </metadata_identification>

      <xsl:sequence select="$id"/>
      <xsl:for-each select="dc:alternateIdentifiers/dc:alternateIdentifier">
        <xsl:sequence select="a:id(., @alternateIdentifierType, ())"/>
      </xsl:for-each>
      <xsl:if test="dc:version"><version><xsl:value-of select="dc:version"/></version></xsl:if>
      <title><xsl:value-of select="$title"/></title>
      <xsl:for-each select="dc:titles/dc:title except $title">
        <alternate_title>
          <title xml:lang="{a:lang(.)}"><xsl:value-of select="."/></title>
          <alternate_title_type>
            <xsl:call-template name="concept">
              <xsl:with-param name="entry" select="a:concept('AlternateTitle', (@titleType, 'Other')[1])"/>
            </xsl:call-template>
          </alternate_title_type>
        </alternate_title>
      </xsl:for-each>

      <xsl:apply-templates select="dc:creators/dc:creator"/>
      <xsl:call-template name="operator-attribution">
        <xsl:with-param name="role" select="'Publisher'"/>
      </xsl:call-template>
      <publication_year><xsl:value-of select="$issued-year"/></publication_year>
      <xsl:apply-templates select="dc:dates/dc:date"/>
      <resource_type>
        <xsl:call-template name="concept">
          <xsl:with-param name="entry" select="a:concept('ResourceType', dc:resourceType/@resourceTypeGeneral)"/>
        </xsl:call-template>
      </resource_type>
      <xsl:if test="dc:language">
        <primary_language>
          <xsl:call-template name="concept">
            <xsl:with-param name="entry" select="a:concept('Language', lower-case(normalize-space(dc:language)))"/>
          </xsl:call-template>
        </primary_language>
      </xsl:if>
      <access_rights>
        <xsl:call-template name="concept">
          <xsl:with-param name="entry" select="a:concept('Access', $supplement/@access)"/>
        </xsl:call-template>
      </access_rights>

      <xsl:apply-templates select="dc:subjects/dc:subject[@subjectScheme = 'Fields of Science and Technology (FOS)']"/>
      <xsl:for-each select="dc:subjects/dc:subject[not(@subjectScheme = 'Fields of Science and Technology (FOS)')]">
        <xsl:if test="@subjectScheme[normalize-space()] or @schemeURI[normalize-space()]
                      or @valueURI[normalize-space()] or @classificationCode[normalize-space()]">
          <xsl:message terminate="yes" select="concat('Neočekávaný řízený předmět: ', .)"/>
        </xsl:if>
        <keyword xml:lang="{a:lang(.)}"><xsl:value-of select="."/></keyword>
      </xsl:for-each>
      <xsl:apply-templates select="dc:descriptions/dc:description"/>
      <xsl:if test="$issued-year ne $source-year">
        <description>
          <description_text xml:lang="cs"><xsl:value-of select="concat(
            'Původní DataCite publicationYear: ', $source-year,
            '. V CCMM je použit rok z DataCite data Issued: ', $issued, '.')"/></description_text>
          <description_type>
            <xsl:call-template name="concept">
              <xsl:with-param name="entry" select="a:concept('DescriptionType', 'TechnicalInfo')"/>
            </xsl:call-template>
          </description_type>
        </description>
      </xsl:if>

      <xsl:apply-templates select="dc:geoLocations/dc:geoLocation"/>
      <xsl:apply-templates select="dc:fundingReferences/dc:fundingReference"/>
      <xsl:apply-templates select="dc:relatedIdentifiers/dc:relatedIdentifier"/>
      <xsl:apply-templates select="$supplement/file" mode="distribution">
        <xsl:with-param name="licence" select="$licence"/>
      </xsl:apply-templates>
    </dataset>
  </xsl:template>

  <xsl:template match="dc:creator">
    <qualified_attribution>
      <attributed_agent>
        <xsl:choose>
          <xsl:when test="dc:creatorName/@nameType = 'Organizational'">
            <organization>
              <xsl:apply-templates select="dc:nameIdentifier"/>
              <name><xsl:value-of select="dc:creatorName"/></name>
            </organization>
          </xsl:when>
          <xsl:otherwise>
            <person>
              <xsl:apply-templates select="dc:nameIdentifier"/>
              <name><xsl:value-of select="dc:creatorName"/></name>
              <xsl:for-each select="dc:givenName"><given_name><xsl:value-of select="."/></given_name></xsl:for-each>
              <xsl:for-each select="dc:familyName"><family_name><xsl:value-of select="."/></family_name></xsl:for-each>
              <xsl:for-each select="dc:affiliation">
                <affiliation>
                  <xsl:if test="@affiliationIdentifier[normalize-space()]">
                    <xsl:sequence select="a:id(@affiliationIdentifier, @affiliationIdentifierScheme, @schemeURI)"/>
                  </xsl:if>
                  <name><xsl:value-of select="."/></name>
                </affiliation>
              </xsl:for-each>
            </person>
          </xsl:otherwise>
        </xsl:choose>
      </attributed_agent>
      <role>
        <xsl:call-template name="concept">
          <xsl:with-param name="entry" select="a:concept('AgentRole', 'Creator')"/>
        </xsl:call-template>
      </role>
    </qualified_attribution>
  </xsl:template>

  <xsl:template match="dc:nameIdentifier">
    <xsl:sequence select="a:id(., @nameIdentifierScheme, @schemeURI)"/>
  </xsl:template>

  <xsl:template match="dc:date">
    <time_reference>
      <temporal_representation><time_instant>
        <xsl:choose>
          <xsl:when test="normalize-space(.) castable as xs:date">
            <date><xsl:value-of select="normalize-space(.)"/></date>
          </xsl:when>
          <xsl:when test="normalize-space(.) castable as xs:dateTime">
            <date_time><xsl:value-of select="normalize-space(.)"/></date_time>
          </xsl:when>
          <xsl:otherwise><xsl:message terminate="yes" select="concat('Nepodporované datum: ', .)"/></xsl:otherwise>
        </xsl:choose>
      </time_instant></temporal_representation>
      <date_type>
        <xsl:call-template name="concept">
          <xsl:with-param name="entry" select="a:concept('TimeReference', @dateType)"/>
        </xsl:call-template>
      </date_type>
      <xsl:if test="@dateInformation[normalize-space()]">
        <date_information xml:lang="und"><xsl:value-of select="@dateInformation"/></date_information>
      </xsl:if>
    </time_reference>
  </xsl:template>

  <xsl:template match="dc:subject">
    <xsl:variable name="entry" select="a:concept('SubjectCategory', normalize-space(.))"/>
    <subject>
      <xsl:call-template name="concept"><xsl:with-param name="entry" select="$entry"/></xsl:call-template>
      <classification_code><xsl:value-of select="$entry/@classification"/></classification_code>
      <subject_scheme>
        <iri>https://vocabs.ccmm.cz/registry/codelist/SubjectCategory/</iri>
        <label xml:lang="en">Subject Category</label>
      </subject_scheme>
    </subject>
  </xsl:template>

  <xsl:template match="dc:description">
    <description>
      <description_text xml:lang="{a:lang(.)}"><xsl:value-of select="."/></description_text>
      <description_type>
        <xsl:call-template name="concept">
          <xsl:with-param name="entry" select="a:concept('DescriptionType', @descriptionType)"/>
        </xsl:call-template>
      </description_type>
    </description>
  </xsl:template>

  <xsl:template match="dc:geoLocation">
    <xsl:if test="*[not(self::dc:geoLocationPlace)] or not(normalize-space(dc:geoLocationPlace))">
      <xsl:message terminate="yes">Tento profil podporuje jen textovou geografickou lokaci.</xsl:message>
    </xsl:if>
    <location>
      <label xml:lang="und"><xsl:value-of select="dc:geoLocationPlace"/></label>
      <relation_type>
        <xsl:call-template name="concept">
          <xsl:with-param name="entry" select="a:concept('LocationRelation', 'Other')"/>
        </xsl:call-template>
      </relation_type>
    </location>
  </xsl:template>

  <xsl:template match="dc:fundingReference">
    <funding_reference>
      <xsl:if test="dc:awardNumber/@awardURI[normalize-space()]">
        <iri><xsl:value-of select="dc:awardNumber/@awardURI"/></iri>
      </xsl:if>
      <xsl:if test="dc:awardNumber"><local_identifier><xsl:value-of select="dc:awardNumber"/></local_identifier></xsl:if>
      <xsl:if test="dc:awardTitle"><award_title><xsl:value-of select="dc:awardTitle"/></award_title></xsl:if>
      <funder><organization>
        <xsl:if test="dc:funderIdentifier">
          <xsl:sequence select="a:id(dc:funderIdentifier, dc:funderIdentifier/@funderIdentifierType, ())"/>
        </xsl:if>
        <name><xsl:value-of select="dc:funderName"/></name>
      </organization></funder>
    </funding_reference>
  </xsl:template>

  <xsl:template match="dc:relatedIdentifier">
    <xsl:variable name="id" select="a:id(., @relatedIdentifierType, ())"/>
    <related_resource>
      <xsl:sequence select="$id"/>
      <xsl:if test="$id/*:iri">
        <resource_url><xsl:value-of select="$id/*:iri"/></resource_url>
      </xsl:if>
      <resource_relation_type>
        <xsl:call-template name="concept">
          <xsl:with-param name="entry" select="a:concept('RelationType', @relationType)"/>
        </xsl:call-template>
      </resource_relation_type>
    </related_resource>
  </xsl:template>

  <xsl:template match="file" mode="distribution">
    <xsl:param name="licence" as="element(dc:rights)" required="yes"/>
    <distribution>
      <distribution_downloadable_file>
        <title><xsl:value-of select="@title"/></title>
        <access_url><xsl:value-of select="../@landing"/></access_url>
        <download_url><iri><xsl:value-of select="@url"/></iri></download_url>
        <format>
          <iri><xsl:value-of select="concat($file-types, @format)"/></iri>
          <label xml:lang="und"><xsl:value-of select="@format"/></label>
        </format>
        <media_type>
          <iri><xsl:value-of select="concat('https://www.iana.org/assignments/media-types/', @media-type)"/></iri>
          <label xml:lang="und"><xsl:value-of select="@media-type"/></label>
        </media_type>
        <byte_size><xsl:value-of select="xs:nonNegativeInteger(@bytes)"/></byte_size>
        <rights>
          <xsl:call-template name="concept">
            <xsl:with-param name="entry" select="a:concept('Access', ../@access)"/>
          </xsl:call-template>
        </rights>
        <licence>
          <iri><xsl:value-of select="$licence/@rightsURI"/></iri>
          <title xml:lang="{a:lang($licence)}"><xsl:value-of select="$licence"/></title>
        </licence>
      </distribution_downloadable_file>
    </distribution>
  </xsl:template>
</xsl:stylesheet>
