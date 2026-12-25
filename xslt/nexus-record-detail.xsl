<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:xsi="http://www.w3.org/2001/XMLSchema"
    xmlns:nx="https://data.nist.gov/od/dm/nexus/experiment/v2.0"
    xmlns:exslt="http://exslt.org/common" 
    xmlns:math="http://exslt.org/math"
    extension-element-prefixes="exslt"
    version="1.0">
    <xsl:output method="html" indent="yes" encoding="UTF-8"/>
    <!-- shared helpers: static/nexuslims/xsl/common.xsl -->
    <xsl:include href="nexuslims:common.xsl"/>

    
    <xsl:param name="xmlName" select="''"/>

    <!-- base URLs of the files and previews: [files] in nexuslims-deploy.toml -->
    <xsl:param name="datasetBaseUrl" select="''"/>
    <xsl:param name="previewBaseUrl" select="''"/>
    <!-- URL of the static files (detail.css, detail.js) -->
    <xsl:param name="staticUrl" select="'/static/'"/>
   
    <!-- This lookup table assigns a color to each instrument's badge so they can be visually distinguished 
       on the list page -->
    <xsl:variable name="instr-color-dictionary">
        <instr instr-PID="FEI-Titan-TEM-635816" name="FEI Titan TEM">#ff7f0e</instr>
        <instr instr-PID="FEI-Titan-STEM-630901" name="FEI Titan STEM">#2ca02c</instr>
        <instr instr-PID="FEI-Quanta200-ESEM-633137" name="FEI Quanta200">#d62728</instr>
        <instr instr-PID="JEOL-JEM3010-TEM-565989" name="JEOL JEM3010">#9467bd</instr>
        <instr instr-PID="FEI-Helios-DB-636663" name="FEI Helios">#8c564b</instr>
        <instr instr-PID="Hitachi-S4700-SEM-606559">#e377c2</instr>
        <instr instr-PID="Hitachi-S5500-SEM-635262" name="Hitachi S5500">#17becf</instr>
        <instr instr-PID="JEOL-JSM7100-SEM-N102656" name="JEOL JSM7100">#bcbd22</instr>
        <instr instr-PID="Philips-EM400-TEM-599910" name="Philips EM400">#bebada</instr>
        <instr instr-PID="Philips-CM30-TEM-540388">#b3de69</instr>
        <instr instr-PID="FEI-Titan-TEM-640918" name="CNST Titan TEM">#25276A</instr>
        <instr instr-PID="Zeiss-LEO_1525_FESEM-927910" name="LEO 1525 SEM">#1a581d</instr>
        <instr instr-PID="FEI-Helios-DB-647035" name="CNST FIB 1">#3f1f5f</instr>
        <instr instr-PID="FEI-Helios-DB-647036" name="CNST FIB 2">#40686f</instr>
        <instr instr-PID="Zeiss-Gemini_300_SEM-936834" name="Gemini 300 SEM">#791212</instr>
        <instr instr-PID="FEI-Quanta_400_SEM-938570" name="Quanta 400 SEM">#154157</instr>
        <instr instr-PID="JEOL-7800F_SEM-N113138" name="JEOL 7800F SEM">#81538d</instr>
        <instr instr-PID="FEI-Titan-ETEM-644764" name="642 FEI Titan ETEM">#CC8B2F</instr>
        <instr instr-PID="Thermo-Scios-DB-9957773" name="647 Scios 2 FIB">#496BC4</instr>
    </xsl:variable>
    <xsl:key name="lookup.instr.color" match="instr" use="@instr-PID"/>
    <!-- records in this schema carry the InstrumentDB handle, so they are matched by instrument name -->
    <xsl:key name="lookup.instr.color.name" match="instr" use="@name"/>
    

    <xsl:template match="/">
        <xsl:apply-templates select="/nx:Experiment"/>
    </xsl:template>
    <xsl:template match="nx:Experiment">
        <xsl:variable name="reservation-date-part">
            <xsl:call-template name="tokenize-select">
                <xsl:with-param name="text" select="nx:summary/nx:start"/>
                <xsl:with-param name="delim">T</xsl:with-param>
                <xsl:with-param name="i" select="1"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="firstfile-date-part">
            <xsl:call-template name="tokenize-select">
                <xsl:with-param name="text" select="nx:data/nx:dataset/nx:dataMetadata[@name = 'Creation Time']"/>
                <xsl:with-param name="delim">T</xsl:with-param>
                <xsl:with-param name="i" select="1"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="title">
            <xsl:choose>
                <xsl:when test="normalize-space(nx:summary/nx:title) != ''">
                    <xsl:value-of select="nx:summary/nx:title"/>
                </xsl:when>
                <xsl:otherwise>
                    <xsl:text>Session on </xsl:text>
                    <xsl:choose>
                        <xsl:when test="normalize-space(nx:summary/nx:instrument) != ''">
                            <xsl:value-of select="nx:summary/nx:instrument"/>
                        </xsl:when>
                        <xsl:otherwise>an unknown instrument</xsl:otherwise>
                    </xsl:choose>
                </xsl:otherwise>
            </xsl:choose>
        </xsl:variable>
        <xsl:variable name="pid">
            <xsl:value-of select="@pid"/>
        </xsl:variable>
        <xsl:variable name="is-calibration"
                      select="normalize-space(nx:sessionType/nx:calibration) = 'true' or normalize-space(nx:sessionType/nx:calibration) = '1'"/>
        <xsl:variable name="is-virtual" select="normalize-space(nx:sessionType/nx:experiment) = 'Virtual'"/>
        <xsl:variable name="expTitle">
            <xsl:choose>
                <xsl:when test="$title = 'No matching calendar event found'">
                    <xsl:text>Untitled experiment</xsl:text>
                    <span class='no-cal-warning'> (No matching calendar event found)</span>
                </xsl:when>
                <xsl:otherwise>
                    <xsl:value-of select="$title"/>
                </xsl:otherwise>
            </xsl:choose>
        </xsl:variable>
        <xsl:variable name="date">
            <xsl:choose>
                <xsl:when test="$reservation-date-part != ''">
                    <xsl:call-template name="localize-date">
                        <xsl:with-param name="date"><xsl:value-of select="$reservation-date-part"/></xsl:with-param>
                    </xsl:call-template>
                </xsl:when>
                <xsl:when test="$firstfile-date-part != ''">
                    <xsl:call-template name="localize-date">
                        <xsl:with-param name="date"><xsl:value-of select="$firstfile-date-part"/></xsl:with-param>
                    </xsl:call-template>
                </xsl:when>
                <xsl:otherwise>Unknown date</xsl:otherwise>
            </xsl:choose>
        </xsl:variable>
        <xsl:variable name="instr-pid" select="string(nx:experimentMetadata/nx:instrument/nx:pid)"/>
        <xsl:variable name="instr-name">
            <xsl:choose>
                <xsl:when test="normalize-space(nx:summary/nx:instrument) != ''"><xsl:value-of select="nx:summary/nx:instrument"/></xsl:when>
                <xsl:otherwise>Unknown instrument</xsl:otherwise>
            </xsl:choose>
        </xsl:variable>
        <xsl:variable name="n-datasets" select="count(nx:data/nx:dataset)"/>
        <xsl:variable name="n-previews" select="count(nx:data/nx:dataset[nx:preview])"/>
        <!-- above this, the metadata is only offered as the JSON file to keep the page light -->
        <xsl:variable name="embed-meta" select="$n-datasets &lt;= 2000"/>

        <!-- read by detail.js: this page always shows every dataset in one table -->
        <div style='display: none;' id="simpleDisplay">false</div>

        <div class="w-100 nx-page" data-record-schema="current">
            <link rel="stylesheet" type="text/css" href="{$staticUrl}nexuslims/css/detail.css"/>
            <link rel="stylesheet" type="text/css" href="{$staticUrl}nexuslims/css/nexus-record-detail.css"/>

            <div id="loading">
                <img src="/static/img/logo_bare.png"/>
            </div>

            <div class="main d-flex" style="padding: 0; position: relative; z-index: 100;" id="top-button-div">

                  <div class="dropdown d-inline-block">
                        <button id="btn-record-actions"
                                type="button"
                                class="btn btn-outline-dark btn-top-group dropdown-toggle"
                                data-bs-toggle="dropdown"
                                aria-expanded="false"
                                title="Record actions">
                            <i class="fas fa-file-alt menu-fa"></i> Edit options
                        </button>

                        <ul class="dropdown-menu" aria-labelledby="btn-record-actions">
                            <li>
                                <button id="btn-edit-record" type="button" class="dropdown-item">
                                    <i class="fas fa-file-alt menu-fa"></i> Edit record in form
                                </button>
                            </li>
                            <li>
                                <button  type="button" class="dropdown-item open-xml-record-btn">
                                    <i class="fas fa-file-code menu-fa"></i> Edit in text editor
                                </button>
                            </li>
                        </ul>
                  </div>

                  <button id="btn-xml-dl" type="button" class="btn btn-outline-dark btn-top-group"
                      data-toggle="tooltip" data-placement="top"
                      title="Download metadata contents of this record as XML">
                      <i class="fas fa-code menu-fa"></i> Download XML
                  </button>

                    <button id="btn-filelisting" type="button"
                            class="btn btn-outline-dark btn-top-group"
                            data-toggle="tooltip" data-placement="top"
                            title="View a file listing (and download the files) of this record"
                            onclick="openModal('filelist-modal');">
                     <i class="fas fa-cloud-download-alt menu-fa"></i> Download files
                    </button>

                <xsl:if test="$pid != ''">
                    <span id='pid-to-copy' style='display: none;'>
                        <xsl:value-of select="$pid"/>
                    </span>
                    <button id="btn-copy-pid" type="button" class="btn btn-outline-dark btn-top-group"
                        data-toggle="tooltip" data-placement="top"
                        title="Click here to copy this record's PID"
                        onclick="copy_and_change_tt()">
                        <i class="fas fa-link menu-fa"></i> Copy record PID
                    </button>
                    <script>
                        document.addEventListener("DOMContentLoaded", function(event) {
                            let tt_text = "Click here to copy this record's PID";

                            $('#btn-copy-pid').mouseout(() => {
                                setTimeout(() => {
                                    $('#btn-copy-pid').attr('data-original-title', tt_text);
                                    $('#btn-copy-pid').tooltip('update');
                                }, 150);
                            })
                        });
                    </script>
                </xsl:if>
                <button id="btn-previous-page" type="button" class="btn btn-outline-dark btn-top-group"
                        data-toggle="tooltip" data-placement="top"
                        title="Go back to the previous page">
                    <i class="fas fa-arrow-left menu-fa"></i> Back to previous
                </button>
            </div>

            <span id='xmlName' style='display: none;'><xsl:value-of select="$xmlName"/></span>

            <button id="to-top-btn" type="button" class="btn btn-primary nx-to-top" value="Top" onclick="toTop()">
                <i class="fa fa-arrow-up"></i> Top
            </button>

            <div class="nx-record">

                <!-- ============ Header: title and key facts ============ -->
                <section class="nx-header" id="record-header">
                    <h1 class="nx-title">
                        <span class="list-record-title">
                            <i class="fas fa-file-alt nx-title-icon"/>
                            <xsl:copy-of select="$expTitle"/>
                        </span>
                    </h1>
                    <div class="nx-facts">
                        <span id="instr-badge" class="nx-chip nx-chip-strong">
                            <xsl:attribute name="style">background-color:<xsl:for-each select="document('')">
                                <xsl:value-of select="(key('lookup.instr.color', $instr-pid) | key('lookup.instr.color.name', string($instr-name)))[1]"/>
                            </xsl:for-each>;</xsl:attribute>
                            <i class="fas fa-microscope"/>
                            <xsl:choose>
                                <xsl:when test="starts-with($instr-pid, 'http')">
                                    <a target="_blank" href="{$instr-pid}" title="View this instrument in InstrumentDB">
                                        <xsl:value-of select="$instr-name"/>
                                    </a>
                                </xsl:when>
                                <xsl:otherwise><xsl:value-of select="$instr-name"/></xsl:otherwise>
                            </xsl:choose>
                        </span>
                        <span class="nx-chip">
                            <i class="far fa-calendar-alt"/>
                            <span>
                            <span class="list-record-date"><xsl:value-of select="$date"/></span>
                            <xsl:if test="nx:summary/nx:start/text() and nx:summary/nx:end/text()">
                                <span class="nx-muted">
                                    <xsl:text>, </xsl:text>
                                    <xsl:value-of select="substring(nx:summary/nx:start, 12, 5)"/>
                                    <xsl:text>–</xsl:text>
                                    <xsl:if test="substring(nx:summary/nx:start, 1, 10) != substring(nx:summary/nx:end, 1, 10)">
                                        <xsl:value-of select="substring(nx:summary/nx:end, 1, 10)"/><xsl:text> </xsl:text>
                                    </xsl:if>
                                    <xsl:value-of select="substring(nx:summary/nx:end, 12, 5)"/>
                                </span>
                            </xsl:if>
                            </span>
                        </span>
                        <span class="nx-chip">
                            <i class="fas fa-user"/>
                            <span class="list-record-experimenter">
                                <xsl:choose>
                                    <xsl:when test="nx:summary/nx:experimenter">
                                        <xsl:for-each select="nx:summary/nx:experimenter">
                                            <xsl:if test="position() > 1">, </xsl:if>
                                            <xsl:value-of select="."/>
                                        </xsl:for-each>
                                    </xsl:when>
                                    <xsl:otherwise>Unknown experimenter</xsl:otherwise>
                                </xsl:choose>
                            </span>
                        </span>
                        <xsl:if test="$is-virtual">
                            <span class="nx-chip nx-chip-strong" style="background-color:#1d4ed8;">Virtual</span>
                        </xsl:if>
                        <xsl:if test="$is-calibration">
                            <span class="nx-chip nx-chip-strong" style="background-color:#c2410c;">Calibration</span>
                        </xsl:if>
                        <a class="nx-chip nx-chip-link" href="#nx-datasets-section">
                            <i class="fas fa-file"/>
                            <xsl:value-of select="$n-datasets"/> dataset<xsl:if test="$n-datasets != 1">s</xsl:if>
                        </a>
                    </div>
                    <xsl:if test="nx:summary/nx:motivation/text()">
                        <p class="nx-motivation"><xsl:value-of select="nx:summary/nx:motivation"/></p>
                    </xsl:if>
                    <xsl:if test="$pid != ''">
                        <div class="nx-pid">
                            <span class="nx-muted">Persistent ID:</span>
                            <xsl:text> </xsl:text>
                            <a href="{$pid}"><xsl:value-of select="$pid"/></a>
                        </div>
                    </xsl:if>
                </section>

                <!-- ============ Summary (same sections as the previous layout) ============ -->
                <div class="nx-summary" id="session_info_column">
                    <div class="nx-summary-col">
                <h3 id="res-info-header">
                    Session Summary
                <xsl:if test="nx:summary/nx:reservationIdentifier/@ref">
                    -
                    <a href="{nx:summary/nx:reservationIdentifier/@ref}" target="_blank"><i class='fa fa-calendar-alt'/></a>
                    <xsl:text> </xsl:text>
                </xsl:if>
                <xsl:call-template name="help-tip">
                    <xsl:with-param name="tip-text">Summary information comes from the reservation or event this record was built from; click the calendar icon (if present) to visit its page</xsl:with-param>
                </xsl:call-template>
                </h3>

                <table class="table upper-table" id="summary-table"
                       style="border-collapse:collapse;">
                    <tr>
                        <th scope="row">Session Type: </th>
                        <td>
                            <xsl:choose>
                                <xsl:when test="$is-virtual">Virtual</xsl:when>
                                <xsl:otherwise>Physical</xsl:otherwise>
                            </xsl:choose>
                            <xsl:text> experiment</xsl:text>
                        </td>
                    </tr>
                    <tr>
                        <th scope="row">Calibration: </th>
                        <td>
                            <xsl:choose>
                                <xsl:when test="$is-calibration">Yes</xsl:when>
                                <xsl:otherwise>No</xsl:otherwise>
                            </xsl:choose>
                        </td>
                    </tr>
                    <xsl:for-each select="nx:summary/nx:experimenter">
                        <tr>
                            <th scope="row">Experimenter: </th>
                            <td><xsl:value-of select="."/></td>
                        </tr>
                    </xsl:for-each>
                    <xsl:for-each select="nx:summary/nx:collaborator">
                        <tr>
                            <th scope="row">Collaborator: </th>
                            <td><xsl:value-of select="."/></td>
                        </tr>
                    </xsl:for-each>
                    <xsl:if test="nx:summary/nx:instrument/text()">
                        <tr>
                            <th scope="row">Instrument: </th>
                            <td>
                                <xsl:choose>
                                    <xsl:when test="starts-with($instr-pid, 'http')">
                                        <a href="{$instr-pid}" target="_blank" title="View this instrument in InstrumentDB">
                                            <xsl:value-of select="nx:summary/nx:instrument"/>
                                            <xsl:text> </xsl:text>
                                            <i class="fas fa-external-link-alt" style="font-size: small;"/>
                                        </a>
                                    </xsl:when>
                                    <xsl:otherwise><xsl:value-of select="nx:summary/nx:instrument"/></xsl:otherwise>
                                </xsl:choose>
                            </td>
                        </tr>
                    </xsl:if>
                    <xsl:if test="nx:experimentMetadata/nx:instrument/nx:freeText/text()">
                        <tr>
                            <th scope="row">Instrument details: </th>
                            <td style="white-space: pre-wrap;"><xsl:value-of select="nx:experimentMetadata/nx:instrument/nx:freeText"/></td>
                        </tr>
                    </xsl:if>
                    <xsl:if test="nx:summary/nx:start/text()">
                        <tr>
                            <th scope="row">Start: </th>
                            <td>
                                <xsl:value-of select="substring-before(concat(nx:summary/nx:start, 'T'), 'T')"/>
                                <xsl:text> – </xsl:text>
                                <xsl:value-of select="substring-after(nx:summary/nx:start, 'T')"/>
                            </td>
                        </tr>
                    </xsl:if>
                    <xsl:if test="nx:summary/nx:end/text()">
                        <tr>
                            <th scope="row">End: </th>
                            <td>
                                <xsl:value-of select="substring-before(concat(nx:summary/nx:end, 'T'), 'T')"/>
                                <xsl:text> – </xsl:text>
                                <xsl:value-of select="substring-after(nx:summary/nx:end, 'T')"/>
                            </td>
                        </tr>
                    </xsl:if>
                    <xsl:if test="nx:summary/nx:reservationIdentifier/text()">
                        <tr>
                            <th scope="row">Reservation ID: </th>
                            <td>
                                <xsl:variable name="res-host"
                                    select="substring-before(substring-after(nx:summary/nx:reservationIdentifier/@ref, '://'), '.')"/>
                                <xsl:if test="$res-host != ''">
                                    <xsl:value-of select="translate($res-host, 'abcdefghijklmnopqrstuvwxyz', 'ABCDEFGHIJKLMNOPQRSTUVWXYZ')"/>
                                    <xsl:text> – </xsl:text>
                                </xsl:if>
                                <xsl:choose>
                                    <xsl:when test="nx:summary/nx:reservationIdentifier/@ref">
                                        <a href="{nx:summary/nx:reservationIdentifier/@ref}" target="_blank"
                                           data-toggle="tooltip" data-placement="right"
                                           title="{nx:summary/nx:reservationIdentifier/@ref}">
                                            <xsl:value-of select="nx:summary/nx:reservationIdentifier"/>
                                            <xsl:text> </xsl:text>
                                            <i class="fas fa-external-link-alt" style="font-size: small;"/>
                                        </a>
                                    </xsl:when>
                                    <xsl:otherwise>
                                        <xsl:value-of select="nx:summary/nx:reservationIdentifier"/>
                                    </xsl:otherwise>
                                </xsl:choose>
                            </td>
                        </tr>
                    </xsl:if>
                    <xsl:if test="nx:summary/nx:notes/text()">
                        <tr>
                            <th scope="row">Notes: </th>
                            <td style="white-space: pre-wrap;"><xsl:value-of select="nx:summary/nx:notes"/></td>
                        </tr>
                    </xsl:if>
                </table>
                    </div>
                    <div class="nx-summary-col">
                <xsl:for-each select="nx:summary/nx:project[*/text()]">
                    <h3 class="proj-info-header">Project Information
                        <xsl:call-template name="help-tip">
                            <xsl:with-param name="tip-text">Project information is extracted from the user's division and group, as well as the reservation associated with this record</xsl:with-param>
                        </xsl:call-template>
                        <xsl:if test="nx:ref/text()">
                            <xsl:text> </xsl:text>
                            <sup>
                                <a href="{nx:ref}" target="_blank" data-toggle="tooltip" data-placement="top"
                                   title="Link to this project's reference"><i class='fa fa-link'/></a>
                            </sup>
                        </xsl:if>
                    </h3>
                    <table class="table upper-table proj-table" style="border-collapse:collapse;">
                        <xsl:if test="nx:name/text()">
                            <tr>
                                <th scope="row">Name: </th>
                                <td><xsl:value-of select="nx:name"/></td>
                            </tr>
                        </xsl:if>
                        <xsl:if test="nx:projectId/text()">
                            <tr>
                                <th scope="row">ID: </th>
                                <td><xsl:value-of select="nx:projectId"/></td>
                            </tr>
                        </xsl:if>
                        <xsl:if test="nx:division/text()">
                            <tr>
                                <th scope="row">Division: </th>
                                <td><xsl:value-of select="nx:division"/></td>
                            </tr>
                        </xsl:if>
                        <xsl:if test="nx:group/text()">
                            <tr>
                                <th scope="row">Group: </th>
                                <td><xsl:value-of select="nx:group"/></td>
                            </tr>
                        </xsl:if>
                    </table>
                </xsl:for-each>

                <xsl:if test="nx:experimentMetadata/nx:otherExperiments/nx:relatedIdentifier">
                    <h3 id="related-info-header">Other Experiments
                        <xsl:call-template name="help-tip">
                            <xsl:with-param name="tip-text">Other records related to this one</xsl:with-param>
                        </xsl:call-template>
                    </h3>
                    <table class="table upper-table" id="related-table" style="border-collapse:collapse;">
                        <xsl:for-each select="nx:experimentMetadata/nx:otherExperiments/nx:relatedIdentifier">
                            <tr>
                                <th scope="row"><xsl:value-of select="@relation"/>: </th>
                                <td>
                                    <xsl:call-template name="link-or-text">
                                        <xsl:with-param name="val" select="string(.)"/>
                                    </xsl:call-template>
                                </td>
                            </tr>
                        </xsl:for-each>
                    </table>
                </xsl:if>

                <xsl:if test="nx:experimentMetadata/nx:sample">
                    <h3 id="sample-info-header">Sample Information
                        <xsl:call-template name="help-tip">
                            <xsl:with-param name="tip-text">Sample information is extracted from the calendar reservation associated with this record</xsl:with-param>
                        </xsl:call-template>
                    </h3>
                    <xsl:choose>
                        <xsl:when test="count(nx:experimentMetadata/nx:sample) = 1">
                            <xsl:variable name="smp" select="nx:experimentMetadata/nx:sample"/>
                            <table class="table upper-table" id="sample-table"
                                style="border-collapse:collapse;">
                                <tr>
                                    <th scope="row">Identifier: </th>
                                    <td>
                                        <xsl:call-template name="link-or-text">
                                            <xsl:with-param name="val" select="string($smp/nx:identifier)"/>
                                        </xsl:call-template>
                                    </td>
                                </tr>
                                <xsl:if test="$smp/nx:freeText/text()">
                                    <tr>
                                        <th scope="row">Free text: </th>
                                        <td style="white-space: pre-wrap;"><xsl:value-of select="$smp/nx:freeText"/></td>
                                    </tr>
                                </xsl:if>
                            </table>
                        </xsl:when>
                        <xsl:otherwise>
                            <table class="table table-condensed table-hover sample-table compact wrap" id="sample-table" border="1"
                                   style="width:90%; border-collapse:collapse; text-align: center;">
                                <thead>
                                    <tr>
                                        <th style='padding-left: 1.0em; padding-right: 1.0em;'>#</th>
                                        <th>Identifier</th>
                                        <th>Free text</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    <xsl:for-each select="nx:experimentMetadata/nx:sample">
                                        <tr>
                                            <td style='padding-left: 1.0em; padding-right: 1.0em;'><xsl:value-of select="position()"/></td>
                                            <td>
                                                <xsl:call-template name="link-or-text">
                                                    <xsl:with-param name="val" select="string(nx:identifier)"/>
                                                </xsl:call-template>
                                            </td>
                                            <td style="white-space: pre-wrap;"><xsl:call-template name="value-or-dash"><xsl:with-param name="val" select="string(nx:freeText)"/></xsl:call-template></td>
                                        </tr>
                                    </xsl:for-each>
                                </tbody>
                            </table>
                        </xsl:otherwise>
                    </xsl:choose>
                </xsl:if>
                    </div>
                </div>

                <!-- ============ Previews ============ -->
                <xsl:if test="$n-previews > 0">
                    <section class="nx-section" id="nx-previews">
                        <h2 class="nx-section-title">Previews <span class="nx-count"><xsl:value-of select="$n-previews"/></span></h2>
                        <div class="nx-gallery">
                            <xsl:for-each select="nx:data/nx:dataset[nx:preview]">
                                <button type="button" class="nx-thumb nx-open" data-ds="{generate-id()}" title="{nx:name}">
                                    <img loading="lazy" alt="">
                                        <xsl:choose>
                                            <xsl:when test="position() &lt;= 50">
                                                <xsl:attribute name="src"><xsl:value-of select="concat($previewBaseUrl, nx:preview[1])"/></xsl:attribute>
                                            </xsl:when>
                                            <xsl:otherwise>
                                                <xsl:attribute name="data-src"><xsl:value-of select="concat($previewBaseUrl, nx:preview[1])"/></xsl:attribute>
                                            </xsl:otherwise>
                                        </xsl:choose>
                                    </img>
                                    <span class="nx-thumb-name"><xsl:value-of select="nx:name"/></span>
                                    <span class="nx-thumb-type"><xsl:call-template name="nx-data-type"/></span>
                                </button>
                            </xsl:for-each>
                        </div>
                    </section>
                </xsl:if>

                <!-- ============ Datasets ============ -->
                <section class="nx-section" id="nx-datasets-section">
                    <div class="nx-section-head">
                        <h2 class="nx-section-title">Datasets <span class="nx-count"><xsl:value-of select="$n-datasets"/></span></h2>
                        <button type="button" class="btn btn-outline-secondary btn-sm" onclick="openModal('filelist-modal');"
                                title="Select files and download them as a zip archive">
                            <i class="fas fa-cloud-download-alt"/> Download several files
                        </button>
                    </div>
                    <div id="nx-root-path" class="nx-muted nx-root-path"></div>
                    <div id="nx-filters" class="nx-filters"></div>
                    <table id="nx-datasets" class="table table-hover nx-table" style="width:100%">
                        <thead>
                            <tr>
                                <th class="nx-col-thumb"><span class="sr-only">Preview</span></th>
                                <th>Name</th>
                                <th>Type</th>
                                <th>Role</th>
                                <th>Created</th>
                                <th class="nx-col-actions"><span class="sr-only">Actions</span></th>
                            </tr>
                        </thead>
                        <tbody>
                            <xsl:for-each select="nx:data/nx:dataset">
                                <xsl:variable name="ext">
                                    <xsl:call-template name="get-file-extension">
                                        <xsl:with-param name="path" select="string(nx:name)"/>
                                    </xsl:call-template>
                                </xsl:variable>
                                <tr data-ds="{generate-id()}" data-ext="{translate($ext, 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', 'abcdefghijklmnopqrstuvwxyz')}">
                                    <xsl:attribute name="data-group"><xsl:call-template name="group-label"/></xsl:attribute>
                                    <td class="nx-col-thumb">
                                        <xsl:choose>
                                            <xsl:when test="nx:preview">
                                                <img class="nx-mini" loading="lazy" alt="" src="{$previewBaseUrl}{nx:preview[1]}"/>
                                            </xsl:when>
                                            <xsl:otherwise>
                                                <span class="nx-ext"><xsl:value-of select="$ext"/></span>
                                            </xsl:otherwise>
                                        </xsl:choose>
                                    </td>
                                    <td class="nx-col-name">
                                        <a href="#" class="nx-open nx-name" data-ds="{generate-id()}"><xsl:value-of select="nx:name"/></a>
                                        <div class="nx-folder">
                                            <xsl:call-template name="get-path-of-file">
                                                <xsl:with-param name="absolute_filename" select="string(nx:location)"/>
                                            </xsl:call-template>
                                        </div>
                                    </td>
                                    <td><xsl:call-template name="nx-data-type"/></td>
                                    <td><xsl:call-template name="role-label"/></td>
                                    <td class="nx-col-date" data-order="{nx:dataMetadata[@name = 'Creation Time']}"><xsl:call-template name="dataset-created"/></td>
                                    <td class="nx-col-actions">
                                        <button type="button" class="btn btn-sm btn-outline-secondary nx-open" data-ds="{generate-id()}">
                                            <i class="fas fa-list-ul"/> Metadata
                                        </button>
                                        <a class="btn btn-sm btn-outline-primary" href="{$datasetBaseUrl}{nx:location}" download="" title="Download {nx:name}">
                                            <i class="fas fa-download"/> Download
                                        </a>
                                    </td>
                                </tr>
                            </xsl:for-each>
                        </tbody>
                    </table>
                </section>
            </div>

            <!-- ============ Dataset panel (filled by nexus-record-detail.js) ============ -->
            <div id="nx-panel-backdrop" class="nx-panel-backdrop"></div>
            <aside id="nx-panel" class="nx-panel" aria-hidden="true" aria-labelledby="nx-panel-title">
                <div class="nx-panel-head">
                    <h3 id="nx-panel-title" class="nx-panel-title"></h3>
                    <button type="button" class="nx-panel-close" aria-label="Close" title="Close (Esc)">&#215;</button>
                </div>
                <div class="nx-panel-body">
                    <img id="nx-panel-img" class="nx-panel-img" alt=""/>
                    <div id="nx-panel-facts" class="nx-panel-facts"></div>
                    <div class="nx-panel-actions">
                        <a id="nx-panel-dl" class="btn btn-primary btn-sm" download=""><i class="fas fa-download"/> Download file</a>
                        <a id="nx-panel-json" class="btn btn-outline-secondary btn-sm" target="_blank"><i class="fas fa-code"/> Metadata (JSON)</a>
                    </div>
                    <input id="nx-panel-search" class="form-control form-control-sm nx-panel-search" type="search" placeholder="Filter metadata"/>
                    <div id="nx-panel-meta"></div>
                </div>
            </aside>

            <!-- per-dataset details, copied into the panel by nexus-record-detail.js -->
            <div id="nx-ds-store" style="display: none;">
                <xsl:for-each select="nx:data/nx:dataset">
                    <div class="nx-ds" id="{generate-id()}-ds" data-name="{nx:name}"
                         data-download="{$datasetBaseUrl}{nx:location}" data-json="{$previewBaseUrl}{nx:location}.json">
                        <xsl:if test="nx:preview">
                            <xsl:attribute name="data-preview"><xsl:value-of select="concat($previewBaseUrl, nx:preview[1])"/></xsl:attribute>
                        </xsl:if>
                        <xsl:attribute name="data-facts">
                            <xsl:call-template name="nx-data-type"/>
                            <xsl:text> · </xsl:text><xsl:call-template name="role-label"/>
                            <xsl:text> · </xsl:text><xsl:call-template name="dataset-created"/>
                            <xsl:if test="nx:format/text()"><xsl:text> · </xsl:text><xsl:value-of select="nx:format"/></xsl:if>
                        </xsl:attribute>
                        <xsl:if test="$embed-meta">
                            <table class="nx-meta-table">
                                <xsl:for-each select="nx:dataMetadata">
                                    <tr>
                                        <xsl:if test="@warning = 'true' or @warning = '1'">
                                            <xsl:attribute name="class">nx-warn</xsl:attribute>
                                        </xsl:if>
                                        <th><xsl:value-of select="@name"/></th>
                                        <td><xsl:call-template name="param-value"/></td>
                                    </tr>
                                </xsl:for-each>
                            </table>
                        </xsl:if>
                    </div>
                </xsl:for-each>
            </div>

                  <div id="filelist-modal" class="modal">
                      <div class="modal-content" style="width: 65vw;">
                          <div class="modal-body">
                              <div class="row filelist-header-row">
                                  <div class="col-xs-10" style="flex-grow: 1;">
                                      <b>Complete filelisting for:</b><br/>
                                      <span class='modal-expTitle'>
                                          <i class="far fa-file-alt results-icon"/>
                                          <xsl:value-of select="$expTitle"/>
                                      </span> - <span class='modal-expDate'><xsl:value-of select="$date"/></span><br/>
                                      <span class='modal-expTitle' style="white-space: pre-line;">Root path:  </span><code id='filelist-rootpath'
                                          style="line-height: 1.25em; display: inline;"><a href="{$datasetBaseUrl}" download="" target="_blank" class="help-tip"
                                          data-toggle="tooltip" data-placement="top" title="Click to view directory structure directly in the browser"></a></code>
                                  </div>
                                  <div class="col-xs-2">
                                      <i class="help-filelist-modal fas fa-question-circle"
                                         style="margin-right: 1em;">
                                          <xsl:attribute name="data-toggle">tooltip</xsl:attribute>
                                          <xsl:attribute name="data-placement">bottom</xsl:attribute>
                                          <xsl:attribute name="data-container">.help-filelist-modal</xsl:attribute>
                                          <xsl:attribute name="title">
  <!-- Do not indent this text, as it affects the tooltip display -->
  This window shows all the datasets identified as part of this record.

  Rows of the table can be selected by clicking anywhere within the row with the mouse.

  The files (and metadata) associated with the selected datasets can be downloaded by clicking on the "Download selected" or "Download all" button (warning, this may take some time for large amounts of data). You can close this dialogue (but not the browser tab!) while the download is processing without interrupting its progress. Do not navigate away from the page, or the download will cancel!

  The textual data from the selected rows (not the actual files) can also be exported to the clipboard, a CSV file, an Excel file, or printed to PDF by using the respective buttons as well.
                                          </xsl:attribute>
                                      </i>
                                      <i class="close-modal fas fa-times" onclick="closeModal('filelist-modal')"/>
                                  </div>
                              </div>
                              <!-- Download progressbar row ((hidden by default by jQuery) -->
                              <div id='progressbar-row' class='row'>
                                  <div class='col-xs-12 w-100' style="">
                                      <div class="progress mb-1" id="progress_bar">
                                          <div class="progress-bar progress-bar-striped progress-bar-animated bg-info" role="progressbar" aria-valuenow="100" aria-valuemin="0" aria-valuemax="100" style="width: 100%">
                                              0%
                                          </div>
                                      </div>
                                  </div>
                              </div>
                              <!-- Download cancel button row (hidden by default by jQuery) -->
                              <div id='btn-cancel-row' class='row'>
                                  <div class='col-xs-12 w-100 mt-0 mb-0'>
                                      <button id="btn-cancel-dl" class="btn btn-danger" type="button"
                                              data-toggle="tooltip" data-placement="right"
                                              title="Canceling the download through the browser will not work, so be sure to use this button to actually stop the file transfer"><i class='fa fa-ban menu-fa' aria-hidden="true"/><span>Cancel download</span></button>
                                  </div>
                              </div>
                              <!-- Download result text row (hidden by default by jQuery) -->
                              <div id='dl-result-row' class='row'>
                                  <div class='col-xs-12 w-100 mt-0 mb-0' style="">
                                      <p id="download-result" class="mt-1 mb-1"></p>
                                  </div>
                              </div>
                              <!-- Download extra message row (hidden by default by jQuery) -->
                              <div id='dl-extra-row' class='row'>
                                  <div class='col-xs-12 w-100 mt-0 mb-0' style="">
                                      <p id="download-extra" class="mt-1 mb-1"></p>
                                  </div>
                              </div>
                              <div class="row mt-0">
                                  <div class='col-xs-12 pt-0 w-100'>
                                      <!-- exactly 7 columns: the page script maps them by position -->
                                      <table id="filelist-table"
                                             class="table table-condensed table-hover filelist-table compact mt-0"
                                             width="100%"
                                             border="1" style="">
                                          <thead>
                                              <tr>
                                                  <th></th>
                                                  <th>
                                                      Dataset Name
                                                      <xsl:call-template name="help-tip">
                                                          <xsl:with-param name="tip-placement">top</xsl:with-param>
                                                          <xsl:with-param name="tip-text">The name given to the dataset (typically the filename)</xsl:with-param>
                                                      </xsl:call-template>
                                                  </th>
                                                  <th>
                                                      Path
                                                      <xsl:call-template name="help-tip">
                                                          <xsl:with-param name="tip-placement">top</xsl:with-param>
                                                          <xsl:with-param name="tip-text">The path (relative to root path, above) containing this dataset (click to view directly in browser)</xsl:with-param>
                                                      </xsl:call-template>
                                                  </th>
                                                  <th id='filelist-size-col'>
                                                      Size
                                                  </th>
                                                  <th id='filelist-type-col'>
                                                      Type
                                                      <xsl:call-template name="help-tip">
                                                          <xsl:with-param name="tip-placement">top</xsl:with-param>
                                                          <xsl:with-param name="tip-text">A label indicating the data type of this dataset (taken from a controlled list)</xsl:with-param>
                                                      </xsl:call-template>
                                                  </th>
                                                  <th class='text-center' id='filelist-json_dl-col'>Meta</th>
                                                  <th class='text-center' id='filelist-data_dl-col'>D/L</th>
                                              </tr>
                                          </thead>
                                          <tbody>
                                              <xsl:for-each select="nx:data/nx:dataset">
                                                  <tr>
                                                      <td></td>
                                                      <td><xsl:value-of select="nx:name"/></td>
                                                      <td class='filepath'>
                                                          <code>
                                                              <a href="{$datasetBaseUrl}" download="" target="_blank">
                                                                  <xsl:call-template name="get-path-of-file">
                                                                      <xsl:with-param name="absolute_filename">
                                                                          <xsl:value-of select="nx:location"/>
                                                                      </xsl:with-param>
                                                                  </xsl:call-template>
                                                              </a>
                                                          </code>
                                                      </td>
                                                      <td>
                                                      </td>
                                                      <td><xsl:call-template name="type-label"/></td>
                                                      <td class='text-center'>
                                                          <a href="{$previewBaseUrl}{nx:location}.json" onclick="$(this).blur()" target="_blank"
                                                             data-toggle="tooltip" data-placement="left" data-html="true"
                                                             title="Click to download this dataset's metadata in JSON format">
                                                              <i class='fa fa-download fa-border param-button' style='margin-left:0;'/>
                                                          </a>
                                                      </td>
                                                      <td class='text-center'>
                                                          <a class="filelisting-dl-cell" href="{$datasetBaseUrl}{nx:location}" onclick="$(this).blur()" download=""
                                                             data-toggle="tooltip" data-placement="left" data-html="true">
                                                              <xsl:attribute name="title">Click to download &#013;<xsl:value-of select='nx:name'/></xsl:attribute>
                                                              <i class='fa fa-download fa-border param-button' style='margin-left:0;'/>
                                                          </a>
                                                      </td>
                                                  </tr>
                                              </xsl:for-each>
                                          </tbody>
                                      </table>
                                  </div>
                              </div>
                          </div>
                      </div>
                  </div>

            <!-- Javascript which supports some capabilities on the generated page -->
            <script type="text/javascript" src="{$staticUrl}nexuslims/js/detail.js"></script>
            <script type="text/javascript" src="{$staticUrl}nexuslims/js/nexus-record-detail.js"></script>
        </div>
    </xsl:template>

    <!--
      - split a string by a given delimiter and then select out a given
      - element
      - @param text   the text to split
      - @param delim  the delimiter to split by (default: a single space)
      - @param i      the number of the element in the split array desired,
      -               where 1 is the first element (default: 1)
      -->
    <xsl:template name="tokenize-select">
      <xsl:param name="text"/>
      <xsl:param name="delim" select="' '"/>
      <xsl:param name="i" select="1"/>

      <xsl:choose>
      
        <!-- we want the first element; we can deliver it  -->
        <xsl:when test="$i=1">
          <xsl:choose>
            <xsl:when test="contains($text,$delim)">
              <xsl:value-of select="substring-before($text,$delim)"/>
            </xsl:when>
            <xsl:otherwise>
              <xsl:value-of select="$text"/>
            </xsl:otherwise>
          </xsl:choose>
        </xsl:when>

        <!-- should not happen -->
        <xsl:when test="$i &lt;= 1"/>

        <!-- need an element that's not first one; strip off the first element
             and recurse into this function -->
        <xsl:otherwise>
          <xsl:call-template name="tokenize-select">
            <xsl:with-param name="text">
              <xsl:value-of select="substring-after($text,$delim)"/>
            </xsl:with-param>
            <xsl:with-param name="delim" select="$delim"/>
            <xsl:with-param name="i" select="$i - 1"/>
          </xsl:call-template>
        </xsl:otherwise>
        
      </xsl:choose>
    </xsl:template>
    
    <!-- Label of a dataset group, from the context dataset: "Image",
         "Spectrum Image", or "Output · Table" when the role isn't Experimental -->
    <xsl:template name="group-label">
        <xsl:if test="@role and @role != 'Experimental'">
            <xsl:call-template name="role-label"/>
            <xsl:text> &#183; </xsl:text>
        </xsl:if>
        <xsl:call-template name="type-label"/>
    </xsl:template>

    <xsl:template name="type-label">
        <xsl:choose>
            <xsl:when test="string(@type) = 'SpectrumImage'">Spectrum Image</xsl:when>
            <xsl:otherwise><xsl:value-of select="@type"/></xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <xsl:template name="role-label">
        <xsl:choose>
            <xsl:when test="@role = 'MasterCalibration'">Master calibration</xsl:when>
            <xsl:when test="@role = 'UserCalibration'">User calibration</xsl:when>
            <xsl:when test="@role"><xsl:value-of select="@role"/></xsl:when>
            <xsl:otherwise>Experimental</xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <!-- Creation time of the context dataset, as "yyyy-mm-dd hh:mm" -->
    <xsl:template name="dataset-created">
        <xsl:variable name="dt" select="string(nx:dataMetadata[@name = 'Creation Time'])"/>
        <xsl:choose>
            <xsl:when test="string($dt) != ''">
                <xsl:value-of select="concat(substring($dt,1,10),' ',substring($dt,12,5))"/>
            </xsl:when>
            <xsl:otherwise>---</xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <!-- Value of the context meta or parameter element, with its unit -->
    <xsl:template name="param-value">
        <xsl:choose>
            <xsl:when test="@name = 'Data Type'">
                <xsl:call-template name="string-replace-all">
                    <xsl:with-param name="text"><xsl:value-of select="current()"/></xsl:with-param>
                    <xsl:with-param name="replace" select="'_'" />
                    <xsl:with-param name="by" select="' '" />
                </xsl:call-template>
            </xsl:when>
            <xsl:when test="@name = 'Creation Time'">
                <xsl:value-of select="concat(substring(., 1, 10), ' ', substring(., 12, 5))"/>
            </xsl:when>
            <xsl:otherwise>
                <xsl:value-of select="current()"/>
            </xsl:otherwise>
        </xsl:choose>
        <xsl:if test="@unit"><xsl:text> </xsl:text><xsl:value-of select="@unit"/></xsl:if>
    </xsl:template>


    <!-- Data Type metadata of the context dataset (underscores as spaces), else its type -->
    <xsl:template name="nx-data-type">
        <xsl:choose>
            <xsl:when test="nx:dataMetadata[@name = 'Data Type']">
                <xsl:call-template name="string-replace-all">
                    <xsl:with-param name="text" select="string(nx:dataMetadata[@name = 'Data Type'])"/>
                    <xsl:with-param name="replace" select="'_'"/>
                    <xsl:with-param name="by" select="' '"/>
                </xsl:call-template>
            </xsl:when>
            <xsl:otherwise><xsl:call-template name="type-label"/></xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <xsl:template name="value-or-dash">
        <xsl:param name="val" select="''"/>
        <xsl:choose>
            <xsl:when test="normalize-space($val) != ''"><xsl:value-of select="$val"/></xsl:when>
            <xsl:otherwise>
                <span data-toggle="tooltip" data-placement="right" title="No value entered">&#8212;</span>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

</xsl:stylesheet>
