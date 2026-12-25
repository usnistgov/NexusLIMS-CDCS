<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
  xmlns:xsi="http://www.w3.org/2001/XMLSchema"
  xmlns:nx="https://data.nist.gov/od/dm/nexus/experiment/v2.0" 
  xmlns:exslt="http://exslt.org/common" extension-element-prefixes="exslt"
  version="1.0">
  <xsl:output method="html" indent="yes" encoding="UTF-8"/>
  <!-- shared helpers: static/nexuslims/xsl/common.xsl -->
  <xsl:include href="nexuslims:common.xsl"/>

  <xsl:param name="detail_url" select="'#'"/>
  <!-- base URLs of the files and previews: [files] in nexuslims-deploy.toml -->
  <xsl:param name="datasetBaseUrl" select="''"/>
  <xsl:param name="previewBaseUrl" select="''"/>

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
  <xsl:key name="ext-by-value" match="ext" use="value"/>

  <!-- NexusLIMS record (nexus-record.xsd): datasets are
       grouped at display time by role (missing role = Experimental) and type -->
  <xsl:key name="dsgroup" match="nx:dataset"
           use="concat(substring('Experimental', 1, 12 * not(@role)), @role, '|', @type)"/>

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
    
    
    <div class='a-result'>
     <div>
       <xsl:element name="a">
         <xsl:attribute name="href">
           <xsl:value-of select="$detail_url"/>
         </xsl:attribute>
         <span class="list-record-title">
             <i class="fas fa-file-alt results-icon"/>
           <xsl:choose>
             <xsl:when test="$title = 'No matching calendar event found'">
               <xsl:text>Untitled experiment</xsl:text>
             </xsl:when>
             <xsl:otherwise>
               <xsl:value-of select="$title"/>
             </xsl:otherwise>
           </xsl:choose>
         </span>
       </xsl:element>
       <xsl:text> </xsl:text>
       <xsl:variable name="built">
         <xsl:choose>
           <xsl:when test="normalize-space(nx:data/nx:dataset[1]/nx:dataMetadata[@name = 'NexusLIMS Extraction Date']) != ''">
             <xsl:value-of select="normalize-space(nx:data/nx:dataset[1]/nx:dataMetadata[@name = 'NexusLIMS Extraction Date'])"/>
           </xsl:when>
           <xsl:otherwise>
             <xsl:value-of select="normalize-space(nx:summary/nx:end)"/>
           </xsl:otherwise>
         </xsl:choose>
       </xsl:variable>
       <xsl:if test="$built != ''">
         <span class="badge list-record-badge nx-recent" data-built="{$built}" hidden="hidden">Recently uploaded</span>
       </xsl:if>
       <xsl:variable name="instr-pid" select="string(nx:experimentMetadata/nx:instrument/nx:pid)"/>
       <xsl:variable name="instr-name" select="normalize-space(nx:summary/nx:instrument)"/>
       <span class="badge list-record-badge nx-instrument-badge" role="button" tabindex="0"
             title="Show only the records from this instrument" data-instrument="{$instr-name}">
         <xsl:attribute name="style">background-color:<xsl:for-each select="document('')">
             <xsl:value-of select="(key('lookup.instr.color', $instr-pid) | key('lookup.instr.color.name', $instr-name))[1]"/>
           </xsl:for-each> !important;</xsl:attribute>
         <xsl:value-of select="nx:summary/nx:instrument"/>
       </span>
       <xsl:if test="normalize-space(nx:sessionType/nx:experiment) = 'Virtual'">
         <span class="badge list-record-badge" style="background-color:#1d4ed8 !important;">Virtual</span>
       </xsl:if>
       <xsl:if test="normalize-space(nx:sessionType/nx:calibration) = 'true' or normalize-space(nx:sessionType/nx:calibration) = '1'">
         <span class="badge list-record-badge" style="background-color:#c2410c !important;">Calibration</span>
       </xsl:if>
       <xsl:variable name="n-groups"
                     select="count(nx:data/nx:dataset[generate-id() = generate-id(key('dsgroup', concat(substring('Experimental', 1, 12 * not(@role)), @role, '|', @type))[1])])"/>
       <span class="badge list-record-badge">
         <xsl:value-of select="count(nx:data/nx:dataset)"/> data file<xsl:if test="count(nx:data/nx:dataset) != 1">s</xsl:if> in <xsl:value-of select="$n-groups"/> group<xsl:if test="$n-groups != 1">s</xsl:if> </span>
        <i class="fa fa-cubes filetypes-icon" style="margin-left:0.75em; font-size: small;"
            data-toggle="tooltip" data-placement="top" title="Filetypes present in record"/><span style="font-size: small;"><xsl:text>: </xsl:text></span>
       
       <!-- badges for unique file extensions -->
       <xsl:variable name="unique-extensions">
         <xsl:call-template name="get-unique-extensions">
           <xsl:with-param name="global" select="true()"/>
         </xsl:call-template>
       </xsl:variable>
       <xsl:call-template name="extensions-to-badges">
         <xsl:with-param name="input" select="exslt:node-set($unique-extensions)"/>
       </xsl:call-template>
       
     </div>
     <div class="experimenter-and-date">
       <span class="list-record-experimenter">
         <xsl:choose>
           <xsl:when test="nx:summary/nx:experimenter">
             <xsl:value-of select="nx:summary/nx:experimenter"/>
           </xsl:when>
           <xsl:otherwise>Unknown experimenter</xsl:otherwise>
         </xsl:choose>
       </span>
       <xsl:text> - </xsl:text>
       <span class="list-record-date">
         <i>
           <xsl:choose>
             <xsl:when test="$reservation-date-part != ''">
               <xsl:call-template name="localize-date">
                 <xsl:with-param name="date">
                   <xsl:value-of select="$reservation-date-part"/>
                 </xsl:with-param>
               </xsl:call-template>
             </xsl:when>
             <xsl:when test="$firstfile-date-part != ''">
               <xsl:call-template name="localize-date">
                 <xsl:with-param name="date">
                   <xsl:value-of select="$firstfile-date-part"/>
                 </xsl:with-param>
               </xsl:call-template>
               <span style="font-size:small; font-style:italic;"> (taken from file timestamps)</span>
             </xsl:when>
             <xsl:otherwise>Unknown date</xsl:otherwise>
           </xsl:choose>
         </i>
       </span>
     </div>
      <xsl:choose>
        <xsl:when test="nx:summary/nx:motivation/text()">
          <div class="motivation-text">
            <span style="font-style:italic;">Motivation: </span><xsl:value-of select="nx:summary/nx:motivation"/>
          </div>
        </xsl:when>
        <xsl:when test="nx:summary/nx:notes/text()">
          <div class="motivation-text">
            <span style="font-style:italic;">Notes: </span><xsl:value-of select="nx:summary/nx:notes"/>
          </div>
        </xsl:when>
      </xsl:choose>
     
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
      <xsl:when test="$i = 1">
        <xsl:choose>
          <xsl:when test="contains($text, $delim)">
            <xsl:value-of select="substring-before($text, $delim)"/>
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
            <xsl:value-of select="substring-after($text, $delim)"/>
          </xsl:with-param>
          <xsl:with-param name="delim" select="$delim"/>
          <xsl:with-param name="i" select="$i - 1"/>
        </xsl:call-template>
      </xsl:otherwise>

    </xsl:choose>
  </xsl:template>
  
  <xsl:template name="get-unique-extensions">
    <xsl:param name="global" select="true()"/>
    <xsl:variable name="selection">
      <xsl:choose>
        <xsl:when test="$global">
          <xsl:copy-of select="//nx:dataset/nx:location"/>
        </xsl:when>
        <xsl:otherwise>
          <xsl:copy-of select="nx:dataset/nx:location"/>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="extension-fragment">
      <xsl:element name="extensions">
        <xsl:for-each select="exslt:node-set($selection)/nx:location">
          <xsl:call-template name="get-file-extension">
            <xsl:with-param name="path">
              <xsl:value-of select="."/>
            </xsl:with-param>
          </xsl:call-template>
        </xsl:for-each>
      </xsl:element>
    </xsl:variable>
    
    <xsl:element name="extensionCount">
      <xsl:for-each select="exslt:node-set($extension-fragment)/extensions">
        <xsl:for-each select="ext[generate-id() = generate-id(key('ext-by-value', value)[1])]">
          <xsl:sort select="value/text()"/>
          <xsl:element name="extension">
            <xsl:attribute name="count">
              <xsl:value-of select="count(key('ext-by-value', value))"/>
            </xsl:attribute>
            <xsl:value-of select="value/text()"/>
          </xsl:element>
        </xsl:for-each>
      </xsl:for-each>
    </xsl:element>
  </xsl:template>

  <xsl:template name="extensions-to-badges">
    <!--  needs to process an input like

<extensionCount>
  <extension count="12">tif</extension>
  <extension count="3">dm3</extension>
</extensionCount>
    
-->
    <xsl:param name="input"/>
    <xsl:for-each select="$input/extensionCount/extension">
      <span style="white-space:nowrap;">
        <xsl:attribute name="data-toggle">tooltip</xsl:attribute>
        <xsl:attribute name="data-placement">bottom</xsl:attribute>
        <xsl:variable name="extension" select="./text()"/>
        <xsl:variable name="tooltip-row" select='$extension-to-tooltip-lookup/row[@ext = $extension]' />
        <xsl:attribute name="title">
          <xsl:choose>
            <xsl:when test="not($tooltip-row)">
              <xsl:text>File extension</xsl:text>
            </xsl:when>
            <xsl:otherwise>
              <xsl:value-of select="$tooltip-row/@tooltip"/>
            </xsl:otherwise>
          </xsl:choose>
        </xsl:attribute>
        <span class="badge-left badge list-record-badge">
          <xsl:value-of select="@count"/>
        </span>
        <span class="badge-right badge list-record-badge">
          <xsl:value-of select="./text()"/>
        </span>
      </span>
      
    </xsl:for-each>
    
  </xsl:template>
  
</xsl:stylesheet>
