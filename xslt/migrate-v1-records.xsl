<?xml version="1.0" encoding="UTF-8"?>
<!--
  Converts a v1 NexusLIMS record (nexus-experiment.xsd, namespace .../experiment/v1.0,
  CDCS template 1) to the record schema (nexus-record.xsd, namespace .../experiment/v2.0,
  template 10). Upload it as an XSLT and select it in the CDCS data migration tool.

  The output is what the record builder writes for the same session:
    @pid                                  kept as is
    title, summary/experimenter,          summary/title, experimenter, collaborator,
      collaborator, instrument (first),     instrument, start, end, motivation
      reservationStart/End, motivation
    id + summary/@ref                     summary/reservationIdentifier (+ @ref)
    project (non-empty fields only)       summary/project; project_id becomes projectId
    acquisitionActivity/dataset           data/dataset, in document order, role kept
                                          (Experimental if missing), type mapped as the
                                          builder does: SpectrumImage -> Spectrum,
                                          Diffraction -> Image, anything else unknown -> Unknown
    dataset/meta + its activity's         dataset/dataMetadata: every file carries its full
      setup/param                           metadata again; a name in both keeps the file's own
                                          value; sorted by name ignoring case, unit and warning
                                          kept, "warnings" and "DatasetType" skipped
    sample                                experimentMetadata/sample: identifier = @ref (the
                                          sample PID), else name, else "Unknown"; freeText =
                                          name (when there is a PID), the descriptions and the
                                          periodic table elements, one per line
    summary/instrument/@pid               experimentMetadata/instrument/pid
    (none)                                sessionType: Physical, not a calibration

  Not carried over (the record schema has no place for them, and records built by NexusLIMS
  don't use them): the activity grouping (seqno, startTime, setup, sampleID, which points to
  the generated sample/@id), sample/@id, and the structured notes of Experiment, activities
  and samples.

  Anything that isn't a v1 Experiment is copied unchanged, so the migration tool reports it
  as not valid instead of stopping.
-->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:v1="https://data.nist.gov/od/dm/nexus/experiment/v1.0"
    xmlns="https://data.nist.gov/od/dm/nexus/experiment/v2.0"
    exclude-result-prefixes="v1">

    <xsl:output method="xml" encoding="UTF-8" indent="yes"/>

    <xsl:variable name="lower" select="'abcdefghijklmnopqrstuvwxyz'"/>
    <xsl:variable name="upper" select="'ABCDEFGHIJKLMNOPQRSTUVWXYZ'"/>
    <xsl:variable name="newline" select="'&#10;'"/>

    <!-- not a v1 record: copy it unchanged -->
    <xsl:template match="/*" priority="-1">
        <xsl:copy-of select="."/>
    </xsl:template>

    <xsl:template match="/v1:Experiment">
        <Experiment>
            <xsl:if test="normalize-space(@pid)">
                <xsl:attribute name="pid"><xsl:value-of select="@pid"/></xsl:attribute>
            </xsl:if>
            <sessionType>
                <experiment>Physical</experiment>
                <calibration>false</calibration>
            </sessionType>
            <xsl:call-template name="summary"/>
            <data>
                <xsl:apply-templates select="v1:acquisitionActivity/v1:dataset"/>
            </data>
            <xsl:call-template name="experiment-metadata"/>
        </Experiment>
    </xsl:template>

    <!-- ============ summary ============ -->

    <xsl:template name="summary">
        <xsl:variable name="summary" select="v1:summary"/>
        <summary>
            <xsl:if test="normalize-space(v1:title)">
                <title><xsl:value-of select="v1:title"/></title>
            </xsl:if>
            <xsl:for-each select="$summary/v1:experimenter[normalize-space()]">
                <experimenter><xsl:value-of select="."/></experimenter>
            </xsl:for-each>
            <xsl:for-each select="$summary/v1:collaborator[normalize-space()]">
                <collaborator><xsl:value-of select="."/></collaborator>
            </xsl:for-each>
            <xsl:if test="normalize-space($summary/v1:instrument[1])">
                <instrument><xsl:value-of select="$summary/v1:instrument[1]"/></instrument>
            </xsl:if>
            <xsl:if test="normalize-space($summary/v1:reservationStart)">
                <start><xsl:value-of select="normalize-space($summary/v1:reservationStart)"/></start>
            </xsl:if>
            <xsl:if test="normalize-space($summary/v1:reservationEnd)">
                <end><xsl:value-of select="normalize-space($summary/v1:reservationEnd)"/></end>
            </xsl:if>
            <xsl:if test="normalize-space(v1:id)">
                <reservationIdentifier>
                    <xsl:if test="normalize-space($summary/@ref)">
                        <xsl:attribute name="ref"><xsl:value-of select="normalize-space($summary/@ref)"/></xsl:attribute>
                    </xsl:if>
                    <xsl:value-of select="v1:id"/>
                </reservationIdentifier>
            </xsl:if>
            <xsl:if test="normalize-space($summary/v1:motivation)">
                <motivation><xsl:value-of select="$summary/v1:motivation"/></motivation>
            </xsl:if>
            <xsl:for-each select="v1:project[*[normalize-space()]]">
                <project>
                    <xsl:if test="normalize-space(v1:name)"><name><xsl:value-of select="v1:name"/></name></xsl:if>
                    <xsl:if test="normalize-space(v1:division)"><division><xsl:value-of select="v1:division"/></division></xsl:if>
                    <xsl:if test="normalize-space(v1:group)"><group><xsl:value-of select="v1:group"/></group></xsl:if>
                    <xsl:if test="normalize-space(v1:project_id)"><projectId><xsl:value-of select="v1:project_id"/></projectId></xsl:if>
                    <xsl:if test="normalize-space(v1:ref)"><ref><xsl:value-of select="normalize-space(v1:ref)"/></ref></xsl:if>
                </project>
            </xsl:for-each>
        </summary>
    </xsl:template>

    <!-- ============ data ============ -->

    <xsl:template match="v1:dataset">
        <xsl:variable name="meta" select="v1:meta"/>
        <!-- the activity's shared parameters, except those the file has its own value for -->
        <xsl:variable name="setup" select="../v1:setup/v1:param[not(@name = $meta/@name)]"/>
        <dataset>
            <xsl:attribute name="type">
                <xsl:choose>
                    <xsl:when test="@type = 'SpectrumImage'">Spectrum</xsl:when>
                    <xsl:when test="@type = 'Diffraction'">Image</xsl:when>
                    <xsl:when test="@type = 'Image' or @type = 'Spectrum' or @type = 'Notes' or @type = 'Misc'">
                        <xsl:value-of select="@type"/>
                    </xsl:when>
                    <xsl:otherwise>Unknown</xsl:otherwise>
                </xsl:choose>
            </xsl:attribute>
            <xsl:attribute name="role">
                <xsl:choose>
                    <xsl:when test="@role = 'MasterCalibration' or @role = 'UserCalibration' or @role = 'Derived'">
                        <xsl:value-of select="@role"/>
                    </xsl:when>
                    <xsl:otherwise>Experimental</xsl:otherwise>
                </xsl:choose>
            </xsl:attribute>
            <name><xsl:value-of select="v1:name"/></name>
            <location><xsl:value-of select="v1:location"/></location>
            <xsl:if test="v1:format">
                <format><xsl:value-of select="v1:format[1]"/></format>
            </xsl:if>
            <xsl:for-each select="v1:description">
                <description><xsl:value-of select="."/></description>
            </xsl:for-each>
            <xsl:for-each select="v1:preview">
                <preview><xsl:value-of select="."/></preview>
            </xsl:for-each>
            <xsl:for-each select="($meta | $setup)[@name and not(@name = 'warnings' or @name = 'DatasetType')]">
                <xsl:sort select="translate(@name, $upper, $lower)"/>
                <dataMetadata name="{@name}">
                    <xsl:if test="normalize-space(@unit)">
                        <xsl:attribute name="unit"><xsl:value-of select="@unit"/></xsl:attribute>
                    </xsl:if>
                    <xsl:if test="@warning = 'true' or @warning = '1'">
                        <xsl:attribute name="warning">true</xsl:attribute>
                    </xsl:if>
                    <xsl:value-of select="."/>
                </dataMetadata>
            </xsl:for-each>
        </dataset>
    </xsl:template>

    <!-- ============ metadata about the experiment ============ -->

    <xsl:template name="experiment-metadata">
        <xsl:variable name="samples"
            select="v1:sample[normalize-space(@ref) or normalize-space(v1:name) or v1:description[normalize-space()] or v1:elements/*]"/>
        <xsl:variable name="instrument-pid" select="normalize-space(v1:summary/v1:instrument[1]/@pid)"/>
        <xsl:if test="$samples or $instrument-pid">
            <experimentMetadata>
                <xsl:for-each select="$samples">
                    <sample>
                        <identifier>
                            <xsl:choose>
                                <xsl:when test="normalize-space(@ref)"><xsl:value-of select="normalize-space(@ref)"/></xsl:when>
                                <xsl:when test="normalize-space(v1:name)"><xsl:value-of select="v1:name"/></xsl:when>
                                <xsl:otherwise>Unknown</xsl:otherwise>
                            </xsl:choose>
                        </identifier>
                        <!-- one line each, with a trailing newline that is cut off below -->
                        <xsl:variable name="lines">
                            <xsl:if test="normalize-space(@ref) and normalize-space(v1:name)">
                                <xsl:value-of select="concat(v1:name, $newline)"/>
                            </xsl:if>
                            <xsl:for-each select="v1:description[normalize-space()]">
                                <xsl:value-of select="concat(., $newline)"/>
                            </xsl:for-each>
                            <xsl:if test="v1:elements/*">
                                <xsl:text>Elements: </xsl:text>
                                <xsl:for-each select="v1:elements/*">
                                    <xsl:value-of select="local-name()"/>
                                    <xsl:if test="position() != last()">, </xsl:if>
                                </xsl:for-each>
                                <xsl:value-of select="$newline"/>
                            </xsl:if>
                        </xsl:variable>
                        <xsl:if test="string-length($lines) &gt; 0">
                            <freeText><xsl:value-of select="substring($lines, 1, string-length($lines) - 1)"/></freeText>
                        </xsl:if>
                    </sample>
                </xsl:for-each>
                <xsl:if test="$instrument-pid">
                    <instrument>
                        <pid><xsl:value-of select="$instrument-pid"/></pid>
                    </instrument>
                </xsl:if>
            </experimentMetadata>
        </xsl:if>
    </xsl:template>

</xsl:stylesheet>
