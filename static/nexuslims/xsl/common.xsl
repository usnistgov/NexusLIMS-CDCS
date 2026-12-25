<?xml version="1.0" encoding="UTF-8"?>
<!-- NexusLIMS record stylesheets: shared helpers, included with
     <xsl:include href="nexuslims:common.xsl"/> (resolved by mdcs_home.utils.xml) -->
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:xsi="http://www.w3.org/2001/XMLSchema"
    xmlns:nx="https://data.nist.gov/od/dm/nexus/experiment/v2.0"
    xmlns:exslt="http://exslt.org/common" 
    xmlns:math="http://exslt.org/math"
    extension-element-prefixes="exslt"
    version="1.0">

    <!--
        These variables control the limit for interactive dataset display. More than this
        number and the stylesheet will revert to a simple file list rather than an
        interactive display of each activity
    -->
    <xsl:variable name="maxDatasetCount">100</xsl:variable>

    <xsl:variable name="month-num-dictionary">
        <month month-number="01">January</month>
        <month month-number="02">February</month>
        <month month-number="03">March</month>
        <month month-number="04">April</month>
        <month month-number="05">May</month>
        <month month-number="06">June</month>
        <month month-number="07">July</month>
        <month month-number="08">August</month>
        <month month-number="09">September</month>
        <month month-number="10">October</month>
        <month month-number="11">November</month>
        <month month-number="12">December</month>
    </xsl:variable>


    <!-- Lookup table for tooltip text for extension badges

Use it like:

<xsl:variable name="value_to_lookup" select="'tif'"/>
<xsl:value-of select='extension-to-tooltip-lookup/row[@ext = $value_to_lookup]'/>
-->
    <xsl:variable name="extension-to-tooltip-lookup-fragment">
        <row ext="" tooltip="File extension" />
        <row ext="dm3" tooltip="Gatan DigitalMicrograph file (v3)" />
        <row ext="dm4" tooltip="Gatan DigitalMicrograph file (v4)" />
        <row ext="tif" tooltip="Tiff-format image" />
        <row ext="tiff" tooltip="Tiff-format image" />
        <row ext="ser" tooltip="FEI .ser file" />
        <row ext="emi" tooltip="FEI .emi file" />
        <row ext="txt" tooltip="Text file" />
        <row ext="dat" tooltip="Custom .dat file" />
        <row ext="spc" tooltip="EDAX EDS spectrum file" />
        <row ext="spd" tooltip="EDAX EDS spectrum image file" />
        <row ext="jpg" tooltip="JPEG-format image" />
        <row ext="jpeg" tooltip="JPEG-format image" />
        <row ext="osc" tooltip="EDAX EBSD file" />
        <row ext="ang" tooltip="EDAX EBSD file" />
        <row ext="h5" tooltip="HDF5 container file" />
        <row ext="hdf5" tooltip="HDF5 container file" />
        <row ext="msa" tooltip="MSA spectrum file" />
        <row ext="xml" tooltip="Custom XML format file" />
        <row ext="csv" tooltip="Comma separated value file" />
        <row ext="xls" tooltip="Excel workbook file" />
        <row ext="xlsx" tooltip="Excel workbook file" />
        <row ext="ppt" tooltip="Powerpoint presentation file" />
        <row ext="pptx" tooltip="Powerpoint presentation file" />
        <row ext="doc" tooltip="Word document file" />
        <row ext="docx" tooltip="Word document file" />
        <row ext="pdf" tooltip="Portable Document Format file" />
        <row ext="spx" tooltip="Bruker spectrum file" />
        <row ext="rpl" tooltip="LISPIX-format spectrum image file" />
        <row ext="rtf" tooltip="Rich text format file" />
        <row ext="oip" tooltip="Oxford Instruments project file" />
        <row ext="oipx" tooltip="Oxford Instruments project file" />
        <row ext="h5oina" tooltip="Oxford Instruments data export file" />
        <row ext="ebsp" tooltip="Oxford EBSD pattern" />
    </xsl:variable>

    <xsl:variable
        name="extension-to-tooltip-lookup"
        select="exslt:node-set($extension-to-tooltip-lookup-fragment)" />

    <!--
      - Format a date given in yyyy-mm-dd format to a text-based format
      - e.g. "2019-10-04" becomes "October 4, 2019"
      - @param date   the date to parse
      -->
    <xsl:template name="localize-date">
        <xsl:param name="date"/>
        <xsl:variable name="month-num">
            <xsl:call-template name="tokenize-select">
                <xsl:with-param name="text">
                    <xsl:value-of select="$date"/>
                </xsl:with-param>
                <xsl:with-param name="delim" select="'-'"/>
                <xsl:with-param name="i" select="2"/>
            </xsl:call-template>
        </xsl:variable>
        
        <!-- read the month table from the variable (not key() on document(''), which
             would load this included module as a document) -->
        <xsl:value-of select="exslt:node-set($month-num-dictionary)/month[@month-number = $month-num]"/>
        <xsl:text> </xsl:text>
        <xsl:call-template name="tokenize-select">
            <xsl:with-param name="text">
                <xsl:value-of select="$date"/>
            </xsl:with-param>
            <xsl:with-param name="delim" select="'-'"/>
            <xsl:with-param name="i" select="3"/>
        </xsl:call-template>
        <xsl:text>, </xsl:text>
        <xsl:call-template name="tokenize-select">
            <xsl:with-param name="text">
                <xsl:value-of select="$date"/>
            </xsl:with-param>
            <xsl:with-param name="delim" select="'-'"/>
            <xsl:with-param name="i" select="1"/>
        </xsl:call-template>
    </xsl:template>

    <!-- 
        Tokenize a path that's forward-slash separated
        into progressively longer parts "/", "/first", 
        "/first/second", etc.
    -->
    <xsl:template name="tokenize-path">
        <xsl:param name="path"/>
        <xsl:param name="separator" select="'/'"/>
        <xsl:param name="prepend" select="''"/>
        
        <xsl:choose>
            <xsl:when test="not(contains($path, $separator))">
                <item>
                    <xsl:value-of select="concat(concat($prepend, $separator), normalize-space($path))"/>
                </item>
            </xsl:when>
            <xsl:otherwise>
                <xsl:variable name="this-part" select="concat($prepend,  normalize-space(substring-before($path, $separator)))"/>
                <item>
                    <xsl:choose>
                        <xsl:when test="$this-part = ''">
                            <xsl:value-of select="$separator"/>
                        </xsl:when>
                        <xsl:otherwise>
                            <xsl:value-of select="$this-part"/>
                        </xsl:otherwise>
                    </xsl:choose>
                </item>
                <xsl:call-template name="tokenize-path">
                    <xsl:with-param name="path" select="substring-after($path, $separator)"/>
                    <xsl:with-param name="prepend" select="concat($this-part, $separator)"/>
                </xsl:call-template>
            </xsl:otherwise>
            </xsl:choose>
    </xsl:template>

    <xsl:template name="get-file-extension">
        <xsl:param name="path"/>
        <xsl:choose>
            <xsl:when test="contains($path, '/')">
                <xsl:call-template name="get-file-extension">
                    <xsl:with-param name="path" select="substring-after($path, '/')"/>
                </xsl:call-template>
            </xsl:when>
            <xsl:when test="contains($path, '.')">
                <xsl:call-template name="TEMP">
                    <xsl:with-param name="x" select="substring-after($path, '.')"/>
                </xsl:call-template>
            </xsl:when>
            <xsl:otherwise>
                <xsl:text>No extension</xsl:text>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <xsl:template name="TEMP">
        <xsl:param name="x"/>
        <xsl:choose>
            <xsl:when test="contains($x, '.')">
                <xsl:call-template name="TEMP">
                    <xsl:with-param name="x" select="substring-after($x, '.')"/>
                </xsl:call-template>
            </xsl:when>
            <xsl:otherwise>
                <xsl:element name="ext">
                    <xsl:element name="value">
                        <xsl:value-of select="$x"/>
                    </xsl:element>
                </xsl:element>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <xsl:template name="dedup-list">
        <!-- Cribbed from https://www.oxygenxml.com/archives/xsl-list/200412/msg00888.html -->
        <xsl:param name="input"/>
        <xsl:param name="to-keep"/>
        <xsl:choose>
            <!-- Our string contains a space, so there are more values to process -->
            <xsl:when test="contains($input, ' ')">
                <!-- Value to test is substring-before -->
                <xsl:variable name="firstWord" select="substring-before($input, ' ')"/>
                
                <xsl:choose>
                    <xsl:when test="not(contains($to-keep, $firstWord))">
                        <xsl:variable name="newString">
                            <xsl:choose>
                                <xsl:when test="string-length($to-keep) = 0">
                                    <xsl:value-of select="$firstWord"/>
                                </xsl:when>
                                <xsl:otherwise>
                                    <xsl:value-of select="$to-keep"/>
                                    <xsl:text> </xsl:text>
                                    <xsl:value-of select="$firstWord"/>
                                </xsl:otherwise>
                            </xsl:choose>
                        </xsl:variable>
                        <xsl:call-template name="dedup-list">
                            <xsl:with-param name="input" select="substring-after($input, ' ')"/>
                            <xsl:with-param name="to-keep" select="$newString"/>
                        </xsl:call-template>
                    </xsl:when>
                    <xsl:otherwise>
                        <xsl:call-template name="dedup-list">
                            <xsl:with-param name="input" select="substring-after($input, ' ')"/>
                            <xsl:with-param name="to-keep" select="$to-keep"/>
                        </xsl:call-template>
                    </xsl:otherwise>
                </xsl:choose>
            </xsl:when>
            <xsl:otherwise>
                <xsl:choose>
                    <xsl:when test="string-length($to-keep) = 0">
                        <xsl:value-of select="$input"/>
                    </xsl:when>
                    <xsl:otherwise>
                        <xsl:choose>
                            <xsl:when test="contains($to-keep, $input)">
                                <xsl:value-of select="$to-keep"/>
                            </xsl:when>
                            <xsl:otherwise>
                                <xsl:value-of select="$to-keep"/>
                                <xsl:text> </xsl:text>
                                <xsl:value-of select="$input"/>
                            </xsl:otherwise>
                        </xsl:choose>
                    </xsl:otherwise>
                </xsl:choose>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <xsl:template name="substring-after-last">
        <xsl:param name="string"/>
        <xsl:param name="char"/>
        
        <xsl:choose>
            <xsl:when test="contains($string, $char)">
                <xsl:call-template name="substring-after-last">
                    <xsl:with-param name="string" select="substring-after($string, $char)"/>
                    <xsl:with-param name="char" select="$char"/>
                </xsl:call-template>
            </xsl:when>
            <xsl:otherwise>
                <xsl:value-of select="$string"/>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <xsl:template name="get-path-of-file">
        <xsl:param name="absolute_filename"/>
        <xsl:variable name="just-filename">
            <xsl:call-template name="substring-after-last">
                <xsl:with-param name="char">/</xsl:with-param>
                <xsl:with-param name="string"><xsl:value-of select="$absolute_filename"/></xsl:with-param>
            </xsl:call-template>
        </xsl:variable>
        
        <xsl:value-of select="substring($absolute_filename, 0, string-length($absolute_filename) - string-length($just-filename))"/>
    </xsl:template>

    <xsl:template name="help-tip">
        <xsl:param name="tip-text"/>
        <xsl:param name="tip-placement" select='"right"'></xsl:param>
        <xsl:element name="sup">
            <xsl:attribute name="class">help-tip</xsl:attribute>
            <xsl:attribute name="data-toggle">tooltip</xsl:attribute>
            <xsl:attribute name="data-placement"><xsl:value-of select="$tip-placement"/></xsl:attribute>
            <xsl:attribute name="title"><xsl:value-of select="$tip-text"/></xsl:attribute>
            <i class='fa fa-question-circle'/>
        </xsl:element>
    </xsl:template>

    <xsl:template name="warning-tip">
        <xsl:param name="tip-text"/>
        <xsl:param name="tip-placement" select='"right"'></xsl:param>
        <xsl:element name="sup">
            <xsl:attribute name="class">warning-tip</xsl:attribute>
            <xsl:attribute name="data-toggle">tooltip</xsl:attribute>
            <xsl:attribute name="data-placement"><xsl:value-of select="$tip-placement"/></xsl:attribute>
            <xsl:attribute name="title"><xsl:value-of select="$tip-text"/></xsl:attribute>
            <i class='fa fa-exclamation-triangle'/>
        </xsl:element>
    </xsl:template>

    <!-- Taken from http://geekswithblogs.net/Erik/archive/2008/04/01/120915.aspx -->
    <xsl:template name="string-replace-all">
        <xsl:param name="text" />
        <xsl:param name="replace" />
        <xsl:param name="by" />
        <xsl:choose>
            <xsl:when test="contains($text, $replace)">
                <xsl:value-of select="substring-before($text,$replace)" />
                <xsl:value-of select="$by" />
                <xsl:call-template name="string-replace-all">
                    <xsl:with-param name="text"
                        select="substring-after($text,$replace)" />
                    <xsl:with-param name="replace" select="$replace" />
                    <xsl:with-param name="by" select="$by" />
                </xsl:call-template>
            </xsl:when>
            <xsl:otherwise>
                <xsl:value-of select="$text" />
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <xsl:template name="strip-tags">
        <xsl:param name="text"/>
        <xsl:comment>From https://ehikioya.com/remove-html-tags-xsl-value/</xsl:comment>
        <xsl:choose>
            <xsl:when test="contains($text, '&lt;')">
                <xsl:value-of select="substring-before($text, '&lt;')"/>
                <xsl:call-template name="strip-tags">
                    <xsl:with-param name="text" select="substring-after($text, '&gt;')"/>
                </xsl:call-template>
            </xsl:when>
            <xsl:otherwise>
                <xsl:value-of select="$text"/>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <!-- This template will take a value and detect if it is a link (simply
         if it starts with http). If so, it will return the value as an anchor
         element, if not, it will just return the value as text -->
    <xsl:template name="link-or-text">
        <xsl:param name='val'/>
        <xsl:choose>
            <xsl:when test="starts-with($val, 'http')">
                <xsl:element name="a">
                    <xsl:attribute name="href">
                        <xsl:value-of select="$val"/>
                    </xsl:attribute>
                    <xsl:attribute name="target">
                        _blank
                    </xsl:attribute>
                    <xsl:value-of select="$val"/>
                </xsl:element>
            </xsl:when>
            <xsl:otherwise>
                <xsl:value-of select="$val"/>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <xsl:template name="replace-string">
        <!-- taken from https://stackoverflow.com/a/27668220/1435788 -->
        <xsl:param name="text"/>
        <xsl:param name="replace"/>
        <xsl:param name="with"/>
        <xsl:choose>
            <xsl:when test="contains($text,$replace)">
                <xsl:value-of select="substring-before($text,$replace)"/>
                <xsl:value-of select="$with"/>
                <xsl:call-template name="replace-string">
                    <xsl:with-param name="text" select="substring-after($text,$replace)"/>
                    <xsl:with-param name="replace" select="$replace"/>
                    <xsl:with-param name="with" select="$with"/>
                </xsl:call-template>
            </xsl:when>
            <xsl:otherwise>
                <xsl:value-of select="$text"/>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <!-- The below URL decode template downloaded from https://skew.org/xml/stylesheets/url-encode/ -->
    <xsl:variable name="hex" select="'0123456789ABCDEF'"/>

    <xsl:variable name="ascii"> !"#$%&amp;'()*+,-./0123456789:;&lt;=&gt;?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\]^_`abcdefghijklmnopqrstuvwxyz{|}~</xsl:variable>

    <xsl:variable name="latin1">&#160;&#161;&#162;&#163;&#164;&#165;&#166;&#167;&#168;&#169;&#170;&#171;&#172;&#173;&#174;&#175;&#176;&#177;&#178;&#179;&#180;&#181;&#182;&#183;&#184;&#185;&#186;&#187;&#188;&#189;&#190;&#191;&#192;&#193;&#194;&#195;&#196;&#197;&#198;&#199;&#200;&#201;&#202;&#203;&#204;&#205;&#206;&#207;&#208;&#209;&#210;&#211;&#212;&#213;&#214;&#215;&#216;&#217;&#218;&#219;&#220;&#221;&#222;&#223;&#224;&#225;&#226;&#227;&#228;&#229;&#230;&#231;&#232;&#233;&#234;&#235;&#236;&#237;&#238;&#239;&#240;&#241;&#242;&#243;&#244;&#245;&#246;&#247;&#248;&#249;&#250;&#251;&#252;&#253;&#254;&#255;</xsl:variable>

    <xsl:template name="decode">
        <xsl:param name="encoded"/>
        <xsl:choose>
            <xsl:when test="contains($encoded,'%')">
                <xsl:value-of select="substring-before($encoded,'%')"/>
                <xsl:variable name="hexpair" select="translate(substring(substring-after($encoded,'%'),1,2),'abcdef','ABCDEF')"/>
                <xsl:variable name="decimal" select="(string-length(substring-before($hex,substring($hexpair,1,1))))*16 + string-length(substring-before($hex,substring($hexpair,2,1)))"/>
                <xsl:choose>
                    <xsl:when test="$decimal &lt; 127 and $decimal &gt; 31">
                        <xsl:value-of select="substring($ascii,$decimal - 31,1)"/>
                    </xsl:when>
                    <xsl:when test="$decimal &gt; 159">
                        <xsl:value-of select="substring($latin1,$decimal - 159,1)"/>
                    </xsl:when>
                    <xsl:otherwise>?</xsl:otherwise>
                </xsl:choose>
                <xsl:call-template name="decode">
                    <xsl:with-param name="encoded" select="substring(substring-after($encoded,'%'),3)"/>
                </xsl:call-template>
            </xsl:when>
            <xsl:otherwise>
                <xsl:value-of select="$encoded"/>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

</xsl:stylesheet>
