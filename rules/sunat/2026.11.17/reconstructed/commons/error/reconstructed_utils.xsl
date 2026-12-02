<?xml version="1.0" encoding="UTF-8"?>
<!--
  Reconstructed by ublguard: templates the published SUNAT rules call but SUNAT does not publish.
-->
<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:dyn="http://exslt.org/dynamic">
  <xsl:template name="getCurrentTaxRate">
    <xsl:param name="id"/>
    <xsl:param name="fecha"/>
    <xsl:param name="catalogo"/>
    <xsl:variable name="dia" select="number(translate(substring($fecha, 1, 10), '-', ''))"/>
    <xsl:value-of select="document(concat('local:///commons/cpe/catalogo/cat_', $catalogo, '.xml'))/l/c[@id = $id and number(@desde) &lt;= $dia and number(@hasta) &gt;= $dia][1]"/>
  </xsl:template>
  <!--
    findElementInCatalogProperty as SFS 2.6 has it, with the catalog lookup DataPower runs.
    SFS replaced the dynamic lookup with a fixed @gre-r attribute and commented out the rules calling it;
    the portal rules call it with other attributes (name, UN_ECE_5153), so the lookup it left commented
    out is restored here.
  -->
  <xsl:template name="findElementInCatalogProperty">
    <xsl:param name="errorCodeValidate"/>
    <xsl:param name="idCatalogo"/>
    <xsl:param name="catalogo"/>
    <xsl:param name="propiedad"/>
    <xsl:param name="valorPropiedad"/>
    <xsl:param name="descripcion" select="''"/>
    <xsl:param name="isError" select="true()"/>
	<xsl:variable name="url_catalogo" select="concat('../../../VALI/commons/cpe/catalogo/cat_',$catalogo,'.xml')"/>
    <xsl:variable name="apos">'</xsl:variable>
    <xsl:variable name="vCondition" select="concat('@id=', $apos,$idCatalogo, $apos,' and @', $propiedad, '=', $apos, $valorPropiedad, $apos)"/>
    <xsl:variable name="dynEval" select="concat('document(',$apos,$url_catalogo,$apos,')/l/c[', $vCondition, ']')"/>
	
	<xsl:if test="count(dyn:evaluate($dynEval)) &lt; 1 ">
      <xsl:choose>
        <xsl:when test="$isError">
          <xsl:call-template name="rejectCall">
            <xsl:with-param name="errorCode" select="$errorCodeValidate"/>
            <xsl:with-param name="errorMessage" select="concat($descripcion,': condicion:',$dynEval,' Valor no se encuentra en el catalogo: ',$catalogo,', ID: ', $idCatalogo, '  (nodo: &quot;',name($idCatalogo/parent::*),'/', name($idCatalogo), '&quot; propiedad ',$propiedad,': &quot;', $valorPropiedad, '&quot;)')"/>
          </xsl:call-template>
        </xsl:when>
        <xsl:otherwise>
          <xsl:call-template name="addWarning">
            <xsl:with-param name="warningCode" select="$errorCodeValidate"/>
            <xsl:with-param name="warningMessage" select="concat($descripcion,': condicion:',$dynEval,' Valor no se encuentra en el catalogo: ',$catalogo,', ID: ', $idCatalogo, '  (nodo: &quot;',name($idCatalogo/parent::*),'/', name($idCatalogo), '&quot; propiedad ',$propiedad,': &quot;', $valorPropiedad, '&quot;)')"/>
          </xsl:call-template>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>

