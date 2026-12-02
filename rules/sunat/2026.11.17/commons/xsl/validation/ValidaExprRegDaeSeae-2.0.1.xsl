<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
	xmlns:xs="http://www.w3.org/2001/XMLSchema"
	xmlns:regexp="http://exslt.org/regular-expressions"
	xmlns="urn:oasis:names:specification:ubl:schema:xsd:Invoice-2"
	xmlns:ds="http://www.w3.org/2000/09/xmldsig#"
	xmlns:ext="urn:oasis:names:specification:ubl:schema:xsd:CommonExtensionComponents-2"
	xmlns:sac="urn:sunat:names:specification:ubl:peru:schema:xsd:SunatAggregateComponents-1"
	xmlns:cbc="urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2"
	xmlns:cac="urn:oasis:names:specification:ubl:schema:xsd:CommonAggregateComponents-2"
	xmlns:dp="http://www.datapower.com/extensions"
	xmlns:date="http://exslt.org/dates-and-times"
	xmlns:msxsl="urn:schemas-microsoft-com:xslt" extension-element-prefixes="dp" exclude-result-prefixes="dp" version="1.0">
	<xsl:include href="local:///commons/error/validate_utils.xsl" dp:ignore-multiple="yes"/>
	<!-- key Documentos Relacionados Duplicados -->
	<xsl:key name="by-document-despatch-reference" match="*[local-name()='Invoice']/cac:DespatchDocumentReference" use="concat(normalize-space(cbc:DocumentTypeCode),' ', cbc:ID)"/>
	<xsl:key name="by-document-additional-reference" match="*[local-name()='Invoice']/cac:AdditionalDocumentReference" use="concat(cbc:DocumentTypeCode,' ', cbc:ID)"/>
	<!-- key Numero de lineas duplicados fin -->
	<xsl:key name="by-invoiceLine-id" match="*[local-name()='Invoice']/cac:InvoiceLine" use="number(cbc:ID)"/>
	<!-- key tributos duplicados por linea -->
	<xsl:key name="by-tributos-in-line" match="cac:InvoiceLine/cac:TaxTotal/cac:TaxSubtotal" use="concat(cac:TaxCategory/cac:TaxScheme/cbc:ID,'-', ../../cbc:ID)"/>
	<!-- key tributos duplicados por cabecera -->
	<xsl:key name="by-tributos-in-root" match="*[local-name()='Invoice']/cac:TaxTotal/cac:TaxSubtotal" use="cac:TaxCategory/cac:TaxScheme/cbc:ID"/>
	<!-- key AdditionalMonetaryTotal duplicados -->
	<xsl:key name="by-AdditionalMonetaryTotal" match="ext:UBLExtensions/ext:UBLExtension/ext:ExtensionContent/sac:AdditionalInformation/sac:AdditionalMonetaryTotal" use="cbc:ID"/>
	<!-- key AdditionalItemProperty duplicados por linea -->
	<xsl:key name="by-namecode-in-line" match="cac:InvoiceLine/cac:Item/cac:AdditionalItemProperty" use="concat(cbc:NameCode, '-', ../../cbc:ID)"/>
	<xsl:template match="/*">
		<!-- 
		===========================================================================================================================================
		Variables 
		===========================================================================================================================================
		-->
		<xsl:variable name="nombreArchivo" select="dp:variable('var://context/cpe/nombreArchivoEnviado')"/>
		<xsl:variable name="numeroRuc" select="substring($nombreArchivo, 1, 11)"/>
		<xsl:variable name="tipoComprobante" select="substring($nombreArchivo, 13, 2)"/>
		<xsl:variable name="numeroSerie" select="substring($nombreArchivo, 16, 4)"/>
		<xsl:variable name="numeroComprobante" select="substring-before(substring($nombreArchivo, 21), '.')"/>
		<xsl:variable name="cbcUBLVersionID" select="cbc:UBLVersionID"/>
		<xsl:variable name="cbcCustomizationID" select="cbc:CustomizationID"/>
		<xsl:variable name="monedaComprobante" select="cbc:DocumentCurrencyCode/text()"/>
		<xsl:variable name="tipoOperacion" select="cbc:InvoiceTypeCode/@listID"/>
		<xsl:variable name="totalValorServicio" select="sum(cac:TaxTotal/cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '1000']]/cbc:TaxableAmount)"/>
		<xsl:variable name="totalIGV" select="sum(cac:TaxTotal/cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '1000']]/cbc:TaxAmount)"/>
		<!--
        ===========================================================================================================================================
        Fin Variables
        ===========================================================================================================================================
        -->
		<!--
        ===========================================================================================================================================
        Datos del comprobante
        ===========================================================================================================================================
        -->
		<!-- [[[ Datos de la cabecera ]]] -->
		<!-- cbc:UBLVersionID No existe el Tag UBL ERROR 2075 -->
		<!--  El valor del Tag UBL es diferente de "2.1" ERROR 2074 -->
		<xsl:call-template name="existAndRegexpValidateElement">
			<xsl:with-param name="errorCodeNotExist" select="'2075'"/>
			<xsl:with-param name="errorCodeValidate" select="'2074'"/>
			<xsl:with-param name="node" select="$cbcUBLVersionID"/>
			<xsl:with-param name="regexp" select="'^(2.1)$'"/>
		</xsl:call-template>
		<!-- cbc:CustomizationID No existe el Tag UBL ERROR 2073 -->
		<!--  El valor del Tag UBL es diferente de "2.0" ERROR 2072 -->
		<xsl:call-template name="existAndRegexpValidateElement">
			<xsl:with-param name="errorCodeNotExist" select="'2073'"/>
			<xsl:with-param name="errorCodeValidate" select="'2072'"/>
			<xsl:with-param name="node" select="$cbcCustomizationID"/>
			<xsl:with-param name="regexp" select="'^(2.0)$'"/>
		</xsl:call-template>
		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4256'"/>
			<xsl:with-param name="node" select="$cbcCustomizationID/@schemeAgencyName"/>
			<xsl:with-param name="regexp" select="'^(PE:SUNAT)$'"/>
			<xsl:with-param name="isError" select="false()"/>
		</xsl:call-template>
		<!-- Numero de Serie del nombre del archivo no coincide con el consignado en el contenido del archivo XML -->
		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'1035'"/>
			<xsl:with-param name="node" select="cbc:ID"/>
			<xsl:with-param name="expresion" select="$numeroSerie != substring(cbc:ID, 1, 4)"/>
		</xsl:call-template>
		<!-- Numero de documento en el nombre del archivo no coincide con el consignado en el contenido del XML -->
		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'1036'"/>
			<xsl:with-param name="node" select="cbc:ID"/>
			<xsl:with-param name="expresion" select="$numeroComprobante != substring(cbc:ID, 6)"/>
		</xsl:call-template>
		<xsl:if test="$tipoComprobante = '56'">
			<xsl:call-template name="regexpValidateElementIfExist">
				<xsl:with-param name="errorCodeValidate" select="'1001'"/>
				<xsl:with-param name="node" select="cbc:ID"/>
				<xsl:with-param name="regexp" select="'^[C][A-Z0-9]{3}-(?!0+$)[0-9]{1,9}$'"/>
			</xsl:call-template>
		</xsl:if>
		<xsl:if test="$tipoComprobante = '28'">
			<xsl:call-template name="regexpValidateElementIfExist">
				<xsl:with-param name="errorCodeValidate" select="'1001'"/>
				<xsl:with-param name="node" select="cbc:ID"/>
				<xsl:with-param name="regexp" select="'^[A-Z0-9]{1,4}-(?!0+$)[0-9]{1,9}$'"/>
			</xsl:call-template>
		</xsl:if>
		<!-- Hora de Emision -->
		<xsl:call-template name="existAndRegexpValidateElement">
			<xsl:with-param name="errorCodeNotExist" select="'2805'"/>
			<xsl:with-param name="errorCodeValidate" select="'3583'"/>
			<xsl:with-param name="node" select="cbc:IssueTime"/>
			<xsl:with-param name="regexp" select="'^(?:[01]\d|2[0-3]):[0-5]\d:[0-5]\d$'"/>
		</xsl:call-template>
		<!-- Fecha de emisión fuera del limite permitido -->
		<xsl:variable name="cbcIssueDate" select="cbc:IssueDate"/>
		<xsl:variable name="cbcIssueTime" select="cbc:IssueTime"/>
		<xsl:variable name="issueDateTime">
			<xsl:choose>
				<xsl:when test="string($cbcIssueTime) != ''">
					<xsl:value-of select="concat($cbcIssueDate, 'T', $cbcIssueTime)"/>
				</xsl:when>
				<xsl:otherwise>
					<xsl:value-of select="concat($cbcIssueDate, 'T00:00:00')"/>
				</xsl:otherwise>
			</xsl:choose>
		</xsl:variable>
		<xsl:variable name="currentDateTime" select="concat(substring(date:date(), 1, 10), 'T', substring(date:time(),1,8))"/>
		<xsl:variable name="diffSeconds" select="date:seconds(date:difference($currentDateTime, $issueDateTime))"/>
		<xsl:if test="$diffSeconds &gt; 172800">
			<xsl:call-template name="rejectCall">
				<xsl:with-param name="errorCode" select="'2329'" />
				<xsl:with-param name="errorMessage" select="concat('Fecha de comprobante mayor en 2 dias: ', $issueDateTime, ' : ', $currentDateTime)" />
			</xsl:call-template>
		</xsl:if>
		<xsl:call-template name="existAndRegexpValidateElement">
			<xsl:with-param name="errorCodeNotExist" select="'1004'"/>
			<xsl:with-param name="errorCodeValidate" select="'1003'"/>
			<xsl:with-param name="node" select="cbc:InvoiceTypeCode"/>
			<xsl:with-param name="regexp" select="'^(56|28)$'"/>
		</xsl:call-template>
		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4251'"/>
			<xsl:with-param name="node" select="cbc:InvoiceTypeCode/@listAgencyName"/>
			<xsl:with-param name="regexp" select="'^(PE:SUNAT)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
		</xsl:call-template>
		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4252'"/>
			<xsl:with-param name="node" select="cbc:InvoiceTypeCode/@listName"/>
			<xsl:with-param name="regexp" select="'^(Tipo de Documento)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
		</xsl:call-template>
		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4253'"/>
			<xsl:with-param name="node" select="cbc:InvoiceTypeCode/@listURI"/>
			<xsl:with-param name="regexp" select="'^(urn:pe:gob:sunat:cpe:see:gem:catalogos:catalogo01)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
		</xsl:call-template>
		<!-- Tipo de moneda del documento -->
		<!-- cbc:DocumentCurrencyCode No existe el Tag UBL ERROR 2070 -->
		<xsl:call-template name="existElement">
			<xsl:with-param name="errorCodeNotExist" select="'2070'"/>
			<xsl:with-param name="node" select="cbc:DocumentCurrencyCode"/>
		</xsl:call-template>
		<xsl:call-template name="findElementInCatalog">
			<xsl:with-param name="errorCodeNotExist" select="'2070'"/>
			<xsl:with-param name="errorCodeValidate" select="'3088'"/>
			<xsl:with-param name="idCatalogo" select="cbc:DocumentCurrencyCode"/>
			<xsl:with-param name="catalogo" select="'02'"/>
		</xsl:call-template>
		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4254'"/>
			<xsl:with-param name="node" select="cbc:DocumentCurrencyCode/@listID"/>
			<xsl:with-param name="regexp" select="'^(ISO 4217 Alpha)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
		</xsl:call-template>
		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4252'"/>
			<xsl:with-param name="node" select="cbc:DocumentCurrencyCode/@listName"/>
			<xsl:with-param name="regexp" select="'^(Currency)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
		</xsl:call-template>
		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4251'"/>
			<xsl:with-param name="node" select="cbc:DocumentCurrencyCode/@listAgencyName"/>
			<xsl:with-param name="regexp" select="'^(United Nations Economic Commission for Europe)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
		</xsl:call-template>
		<!--
        ===========================================================================================================================================
        Fin Datos del comprobante
        ===========================================================================================================================================
        -->
		<!--
        ===========================================================================================================================================
        Datos del Emisor
        ===========================================================================================================================================
        -->
		<xsl:apply-templates select="cac:AccountingSupplierParty">
			<xsl:with-param name="tipoOperacion" select="$tipoOperacion"/>
			<xsl:with-param name="numeroRuc" select="$numeroRuc"/>
		</xsl:apply-templates>
		<!--
        ===========================================================================================================================================
        Datos del cliente o receptor
        ===========================================================================================================================================
        -->
		<xsl:apply-templates select="cac:AccountingCustomerParty">
			<xsl:with-param name="tipoOperacion" select="$tipoOperacion"/>
		</xsl:apply-templates>
		<!--
        ===========================================================================================================================================
        Datos del detalle
        ===========================================================================================================================================
        -->
		<xsl:apply-templates select="cac:InvoiceLine">
			<xsl:with-param name="root" select="."/>
		</xsl:apply-templates>
		<!--
        ===========================================================================================================================================
        Totales generales
        ===========================================================================================================================================
        -->
		<!-- 19. Monto total de tributos-->
		<xsl:call-template name="existElement">
			<xsl:with-param name="errorCodeNotExist" select="'2956'" />
			<xsl:with-param name="node" select="cac:TaxTotal" />
		</xsl:call-template>
		<xsl:call-template name="isTrueExpresionEmptyNode">
			<xsl:with-param name="errorCodeValidate" select="'3024'" />
			<xsl:with-param name="node" select="cac:TaxTotal/cbc:TaxAmount" />
			<xsl:with-param name="expresion" select="count(cac:TaxTotal) &gt; 1" />
			<xsl:with-param name="descripcion" select="concat('Error node: cac/TaxTotal', ', INFO' )"/>
		</xsl:call-template>
		<xsl:apply-templates select="cac:TaxTotal" mode="cabecera">
			<xsl:with-param name="root" select="."/>
		</xsl:apply-templates>
		<!-- Importe total -->
		<xsl:call-template name="existAndValidateValueTwoDecimal">
			<xsl:with-param name="errorCodeNotExist" select="'2062'"/>
			<xsl:with-param name="errorCodeValidate" select="'2062'"/>
			<xsl:with-param name="node" select="cac:LegalMonetaryTotal/cbc:PayableAmount"/>
			<xsl:with-param name="isGreaterCero" select="false()"/>
		</xsl:call-template>
		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'3279'" />
			<xsl:with-param name="node" select="cac:LegalMonetaryTotal/cbc:PayableAmount" />
			<xsl:with-param name="expresion" select="(($totalValorServicio + $totalIGV) - number(cac:LegalMonetaryTotal/cbc:PayableAmount) &gt; 1)
				or (number(cac:LegalMonetaryTotal/cbc:PayableAmount) - ($totalValorServicio + $totalIGV) &gt; 1)" />
		</xsl:call-template>
		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'2337'"/>
			<xsl:with-param name="node" select="cac:LegalMonetaryTotal/cbc:PayableAmount/@currencyID"/>
			<xsl:with-param name="expresion" select="cac:LegalMonetaryTotal/cbc:PayableAmount/@currencyID != $monedaComprobante"/>
		</xsl:call-template>
		<!-- INFORMACION ADICIONAL -->
		<xsl:apply-templates select="cac:InvoiceLine" mode="adicionales">
			<xsl:with-param name="root" select="."/>
		</xsl:apply-templates>
		<!-- Retornamos el comprobante al flujo necesario para lotes -->
		<xsl:copy-of select="."/>
	</xsl:template>
	<!-- [[[ Datos del Emisor ]]] -->
	<xsl:template match="cac:AccountingSupplierParty">
		<xsl:param name="tipoOperacion" select="'-'"/>
		<xsl:param name="numeroRuc"/>
		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'3089'"/>
			<xsl:with-param name="node" select="cac:Party/cac:PartyIdentification"/>
			<xsl:with-param name="expresion" select="count(cac:Party/cac:PartyIdentification) &gt; 1"/>
		</xsl:call-template>
		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'1034'" />
			<xsl:with-param name="node" select="cac:Party/cac:PartyIdentification/cbc:ID" />
			<xsl:with-param name="expresion" select="$numeroRuc != cac:Party/cac:PartyIdentification/cbc:ID" />
		</xsl:call-template>
		<xsl:call-template name="existAndRegexpValidateElement">
			<xsl:with-param name="errorCodeNotExist" select="'1008'"/>
			<xsl:with-param name="errorCodeValidate" select="'1007'"/>
			<xsl:with-param name="node" select="cac:Party/cac:PartyIdentification/cbc:ID/@schemeID"/>
			<xsl:with-param name="regexp" select="'^(6)$'"/>
		</xsl:call-template>
		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4255'"/>
			<xsl:with-param name="node" select="cac:Party/cac:PartyIdentification/cbc:ID/@schemeName"/>
			<xsl:with-param name="regexp" select="'^(Documento de Identidad)$'"/>
			<xsl:with-param name="isError" select="false()"/>
		</xsl:call-template>
		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4256'"/>
			<xsl:with-param name="node" select="cac:Party/cac:PartyIdentification/cbc:ID/@schemeAgencyName"/>
			<xsl:with-param name="regexp" select="'^(PE:SUNAT)$'"/>
			<xsl:with-param name="isError" select="false()"/>
		</xsl:call-template>
		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4257'"/>
			<xsl:with-param name="node" select="cac:Party/cac:PartyIdentification/cbc:ID/@schemeURI"/>
			<xsl:with-param name="regexp" select="'^(urn:pe:gob:sunat:cpe:see:gem:catalogos:catalogo06)$'"/>
			<xsl:with-param name="isError" select="false()"/>
		</xsl:call-template>
		<!-- Apellidos y nombres, denominación o razón social -->
		<xsl:call-template name="existElement">
			<xsl:with-param name="errorCodeNotExist" select="'1037'"/>
			<xsl:with-param name="node" select="cac:Party/cac:PartyLegalEntity/cbc:RegistrationName"/>
		</xsl:call-template>
		<xsl:call-template name="validateAlfanumericWithoutWhitespacesIfExistsXSLT1">
			<xsl:with-param name="errorCodeValidate" select="'4338'"/>
			<xsl:with-param name="minCharacters" select="3"/>
			<xsl:with-param name="maxCharacters" select="250"/>
			<xsl:with-param name="node" select="cac:Party/cac:PartyLegalEntity/cbc:RegistrationName" />
			<xsl:with-param name="isError" select ="false()"/>
		</xsl:call-template>
		<xsl:call-template name="validateStrictAlfanumericIfExistsXSLT1">
			<xsl:with-param name="errorCodeValidate" select="'3460'"/>
			<xsl:with-param name="minCharacters" select="3"/>
			<xsl:with-param name="maxCharacters" select="3"/>
			<xsl:with-param name="node" select="cac:Party/cac:PartyLegalEntity/cac:RegistrationAddress/cbc:AddressTypeCode" />
			<xsl:with-param name="isError" select ="true()"/>
		</xsl:call-template>
	</xsl:template>
	<!-- [[[ Datos del Receptor ]]] -->
	<xsl:template match="cac:AccountingCustomerParty">
		<xsl:param name="tipoOperacion" select="'-'"/>
		<!--Datos del pasajero-->
		<xsl:if test="cac:Party/cac:PartyLegalEntity/cbc:RegistrationName">
			<xsl:call-template name="validateAlfanumericWithoutWhitespacesIfExistsXSLT1">
				<xsl:with-param name="errorCodeValidate" select="'4469'"/>
				<xsl:with-param name="minCharacters" select="3"/>
				<xsl:with-param name="maxCharacters" select="250"/>
				<xsl:with-param name="node" select="cac:Party/cac:PartyLegalEntity/cbc:RegistrationName" />
				<xsl:with-param name="isError" select ="false()"/>
			</xsl:call-template>
		</xsl:if>
		<!--Datos del adquiriente-->
		<xsl:if test="cac:Party/cac:PartyLegalEntity/cac:ShareholderParty/cac:Party/cac:PartyLegalEntity/cbc:RegistrationName">
			<xsl:call-template name="validateAlfanumericWithoutWhitespacesIfExistsXSLT1">
				<xsl:with-param name="errorCodeValidate" select="'2022'"/>
				<xsl:with-param name="minCharacters" select="3"/>
				<xsl:with-param name="maxCharacters" select="250"/>
				<xsl:with-param name="node" select="cac:Party/cac:PartyLegalEntity/cac:ShareholderParty/cac:Party/cac:PartyLegalEntity/cbc:RegistrationName" />
				<xsl:with-param name="isError" select ="true()"/>
			</xsl:call-template>
		</xsl:if>
	</xsl:template>
	<!-- [[[ Totales ]]]-->
	<xsl:template match="cac:TaxTotal" mode="cabecera">
		<xsl:param name="root"/>
		<xsl:variable name="codigoTributo" select="cac:TaxSubtotal/cac:TaxCategory/cac:TaxScheme/cbc:ID"/>
		<xsl:variable name="monedaDocumento" select="$root/cbc:DocumentCurrencyCode"/>
		<xsl:variable name="totalImpuestos" select="cbc:TaxAmount"/>
		<xsl:variable name="sumaImpuestos" select="sum(cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '1000']]/cbc:TaxAmount)"/>
		<xsl:call-template name="existAndValidateValueTwoDecimal">
			<xsl:with-param name="errorCodeNotExist" select="'3020'"/>
			<xsl:with-param name="errorCodeValidate" select="'3020'"/>
			<xsl:with-param name="node" select="cbc:TaxAmount"/>
			<xsl:with-param name="isGreaterCero" select="false()"/>
		</xsl:call-template>
		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'3068'" />
			<xsl:with-param name="node" select="cac:TaxSubtotal/cac:TaxCategory/cac:TaxScheme/cbc:ID" />
			<xsl:with-param name="expresion" select="count(key('by-tributos-in-root', cac:TaxSubtotal/cac:TaxCategory/cac:TaxScheme/cbc:ID)) &gt; 1" />
			<xsl:with-param name="descripcion" select="concat('Error Tributo ', $codigoTributo)"/>
		</xsl:call-template>
		<xsl:apply-templates select="cac:TaxSubtotal" mode="cabecera">
			<xsl:with-param name="root" select="$root"/>
		</xsl:apply-templates>
		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'3294'"/>
			<xsl:with-param name="node" select="cbc:TaxAmount" />
			<xsl:with-param name="expresion" select="$totalImpuestos != $sumaImpuestos " />
		</xsl:call-template>
		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'2337'"/>
			<xsl:with-param name="node" select="cbc:TaxAmount/@currencyID"/>
			<xsl:with-param name="expresion" select="cbc:TaxAmount/@currencyID != $monedaDocumento"/>
		</xsl:call-template>
	</xsl:template>
	<xsl:template match="cac:TaxSubtotal" mode="cabecera">
		<xsl:param name="root"/>
		<xsl:variable name="codigoTributo" select="cac:TaxCategory/cac:TaxScheme/cbc:ID"/>
		<xsl:variable name="totalLineExtensionAmount" select="sum($root/cac:InvoiceLine[cac:TaxTotal/cac:TaxSubtotal/cac:TaxCategory/cac:TaxScheme/cbc:ID = '1000']/cbc:LineExtensionAmount)" />
		<xsl:variable name="monedaDocumento" select="$root/cbc:DocumentCurrencyCode"/>
		<xsl:variable name="sumatoriaIGV" select="sum($root/cac:TaxTotal/cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '1000']]/cbc:TaxAmount)"/>
		<xsl:variable name="totalTaxableAmount" select="sum($root/cac:TaxTotal/cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '1000']]/cbc:TaxableAmount)"/>
		<xsl:variable name="tasaImpuesto">
			<xsl:choose>
				<xsl:when test="cac:TaxCategory[cac:TaxScheme/cbc:ID[text() = '1000']]/cbc:Percent">
					<xsl:value-of select="number(cac:TaxCategory[cac:TaxScheme/cbc:ID[text() = '1000']]/cbc:Percent) div 100"/>
				</xsl:when>
				<xsl:otherwise>
					<xsl:text>0</xsl:text>
				</xsl:otherwise>
			</xsl:choose>
		</xsl:variable>
		<xsl:if test="cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '1000']">
			<xsl:call-template name="existElement">
				<xsl:with-param name="errorCodeNotExist" select="'3587'"/>
				<xsl:with-param name="node" select="cbc:TaxableAmount"/>
			</xsl:call-template>
		</xsl:if>
		<xsl:call-template name="existAndValidateValueTwoDecimal">
			<xsl:with-param name="errorCodeNotExist" select="'3588'"/>
			<xsl:with-param name="errorCodeValidate" select="'3588'"/>
			<xsl:with-param name="node" select="cbc:TaxableAmount"/>
			<xsl:with-param name="isGreaterCero" select="false()"/>
			<xsl:with-param name="descripcion" select="concat('Error Tributo ', $codigoTributo, ', INFO')"/>
		</xsl:call-template>
		<xsl:if test="cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '1000']">
			<xsl:call-template name="isTrueExpresion">
				<xsl:with-param name="errorCodeValidate" select="'3589'"/>
				<xsl:with-param name="node" select="cbc:TaxableAmount"/>
				<xsl:with-param name="expresion" select="number(cbc:TaxableAmount) != sum($root/cac:InvoiceLine/cbc:LineExtensionAmount)"/>
			</xsl:call-template>
		</xsl:if>
		<xsl:if test="cbc:TaxableAmount/@currencyID">
			<xsl:call-template name="isTrueExpresion">
				<xsl:with-param name="errorCodeValidate" select="'2337'"/>
				<xsl:with-param name="node" select="cbc:TaxableAmount/@currencyID"/>
				<xsl:with-param name="expresion" select="cbc:TaxableAmount/@currencyID != $monedaDocumento"/>
			</xsl:call-template>
		</xsl:if>
		<xsl:call-template name="existAndValidateValueTwoDecimal">
			<xsl:with-param name="errorCodeNotExist" select="'2048'"/>
			<xsl:with-param name="errorCodeValidate" select="'2048'"/>
			<xsl:with-param name="node" select="cbc:TaxAmount"/>
			<xsl:with-param name="isGreaterCero" select="false()"/>
			<xsl:with-param name="descripcion" select="concat('Error Tributo ', $codigoTributo, ', INFO')"/>
		</xsl:call-template>
		<xsl:if test="cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '1000']">
			<xsl:call-template name="existAndValidateDynamicDecimalV2">
				<xsl:with-param name="errorCodeNotExist" select="3594"/>
				<xsl:with-param name="errorCodeValidate" select="3595"/>
				<xsl:with-param name="node" select ="cac:TaxCategory/cbc:Percent"/>
				<xsl:with-param name="maxEnteros" select ="3"/>
				<xsl:with-param name="maxDecimales" select ="5"/>
				<xsl:with-param name="isGreaterCero" select ="false()"/>
				<xsl:with-param name="isError" select ="true()"/>
				<xsl:with-param name="descripcion" select="concat('Error Tributo ', $codigoTributo)"/>
			</xsl:call-template>
			<xsl:variable name="tasaIgvVigente" select="18"/>
			<xsl:call-template name="isTrueExpresion">
				<xsl:with-param name="errorCodeValidate" select="'3596'" />
				<xsl:with-param name="node" select="cac:TaxCategory/cbc:Percent" />
				<xsl:with-param name="expresion" select="cac:TaxCategory/cbc:Percent != $tasaIgvVigente" />
			</xsl:call-template>
		</xsl:if>
		<xsl:if test="cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '1000']">
			<xsl:call-template name="isTrueExpresion">
				<xsl:with-param name="errorCodeValidate" select="'3291'" />
				<xsl:with-param name="node" select="cbc:TaxAmount" />
				<xsl:with-param name="expresion" select="cbc:TaxAmount &lt; (($totalTaxableAmount * $tasaImpuesto) - 1) or cbc:TaxAmount &gt; (($totalTaxableAmount * $tasaImpuesto) + 1)" />
				<!--xsl:with-param name="expresion" select="(($totalTaxableAmount * $tasaImpuesto)  &gt; 1)
					or ($sumatoriaIGV - ($totalTaxableAmount * $tasaImpuesto) &gt; 1)" /-->
			</xsl:call-template>
		</xsl:if>
		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'2337'"/>
			<xsl:with-param name="node" select="cbc:TaxAmount/@currencyID"/>
			<xsl:with-param name="expresion" select="cbc:TaxAmount/@currencyID != $monedaDocumento"/>
		</xsl:call-template>		
		<xsl:call-template name="existElementV2">
			<xsl:with-param name="errorCodeNotExist" select="'3059'"/>
			<xsl:with-param name="node" select="cac:TaxCategory/cac:TaxScheme/cbc:ID"/>
			<!--xsl:with-param name="descripcion" select="concat('Error Tributo ', $codigoTributo, ', INFO')"/-->
		</xsl:call-template>
		<xsl:call-template name="findElementInCatalog">
			<xsl:with-param name="catalogo" select="'05'"/>
			<xsl:with-param name="idCatalogo" select="cac:TaxCategory/cac:TaxScheme/cbc:ID"/>
			<xsl:with-param name="errorCodeValidate" select="'3007'"/>
		</xsl:call-template>
		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'3007'"/>
			<xsl:with-param name="node" select="cac:TaxCategory/cac:TaxScheme/cbc:ID"/>
			<xsl:with-param name="regexp" select="'^(1000)$'"/>
			<xsl:with-param name="isError" select="true()"/>
			<xsl:with-param name="descripcion" select="concat('El codigo de tributo debe ser ', '1000', ', INFO')"/>
		</xsl:call-template>
		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4255'"/>
			<xsl:with-param name="node" select="cac:TaxCategory/cac:TaxScheme/cbc:ID/@schemeName"/>
			<xsl:with-param name="regexp" select="'^(Codigo de tributos)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
			<xsl:with-param name="descripcion" select="concat('Error Tributo: ', $codigoTributo, ', INFO')"/>
		</xsl:call-template>
		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4256'"/>
			<xsl:with-param name="node" select="cac:TaxCategory/cac:TaxScheme/cbc:ID/@schemeAgencyName"/>
			<xsl:with-param name="regexp" select="'^(PE:SUNAT)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
			<xsl:with-param name="descripcion" select="concat('Error Tributo: ', $codigoTributo, ', INFO')"/>
		</xsl:call-template>
		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4257'"/>
			<xsl:with-param name="node" select="cac:TaxCategory/cac:TaxScheme/cbc:ID/@schemeURI"/>
			<xsl:with-param name="regexp" select="'^(urn:pe:gob:sunat:cpe:see:gem:catalogos:catalogo05)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
			<xsl:with-param name="descripcion" select="concat('Error Tributo: ', $codigoTributo, ', INFO')"/>
		</xsl:call-template>
		<xsl:call-template name="existElement">
			<xsl:with-param name="errorCodeNotExist" select="'2054'"/>
			<xsl:with-param name="node" select="cac:TaxCategory/cac:TaxScheme/cbc:Name"/>
			<xsl:with-param name="descripcion" select="concat('Error Tributo ', $codigoTributo, ', INFO')"/>
		</xsl:call-template>
		<xsl:call-template name="findElementInCatalogProperty">
			<xsl:with-param name="errorCodeValidate" select="'2964'"/>
			<xsl:with-param name="catalogo" select="'05'"/>
			<xsl:with-param name="propiedad" select="'name'"/>
			<xsl:with-param name="idCatalogo" select="cac:TaxCategory/cac:TaxScheme/cbc:ID"/>
			<xsl:with-param name="valorPropiedad" select="cac:TaxCategory/cac:TaxScheme/cbc:Name"/>
			<xsl:with-param name="descripcion" select="concat('Error Tributo ', $codigoTributo, ', INFO')"/>
		</xsl:call-template>
		<xsl:call-template name="existElement">
			<xsl:with-param name="errorCodeNotExist" select="'2052'"/>
			<xsl:with-param name="node" select="cac:TaxCategory/cac:TaxScheme/cbc:TaxTypeCode"/>
			<xsl:with-param name="descripcion" select="concat('Error Tributo ', $codigoTributo, ', INFO')"/>
		</xsl:call-template>
		<xsl:call-template name="findElementInCatalogProperty">
			<xsl:with-param name="errorCodeValidate" select="'2961'"/>
			<xsl:with-param name="catalogo" select="'05'"/>
			<xsl:with-param name="propiedad" select="'UN_ECE_5153'"/>
			<xsl:with-param name="idCatalogo" select="cac:TaxCategory/cac:TaxScheme/cbc:ID"/>
			<xsl:with-param name="valorPropiedad" select="cac:TaxCategory/cac:TaxScheme/cbc:TaxTypeCode"/>
			<xsl:with-param name="descripcion" select="concat('Error Tributo ', $codigoTributo, ', INFO')"/>
		</xsl:call-template>
	</xsl:template>
	<!-- [[[ Datos del Detalle o Item ]]] -->
	<xsl:template match="cac:InvoiceLine">
		<xsl:param name="root"/>
		<xsl:variable name="nroLinea" select="cbc:ID"/>
		<xsl:variable name="monedaComprobante" select="$root/cbc:DocumentCurrencyCode/text()"/>
		<xsl:variable name="tipoOperacion" select="$root/cbc:InvoiceTypeCode/@listID"/>
		<xsl:variable name="codigoPrecio" select="cac:PricingReference/cac:AlternativeConditionPrice/cbc:PriceTypeCode"/>
		<!-- Numero de item -->
		<xsl:call-template name="existAndRegexpValidateElement">
			<xsl:with-param name="errorCodeNotExist" select="'2023'"/>
			<xsl:with-param name="errorCodeValidate" select="'2023'"/>
			<xsl:with-param name="node" select="cbc:ID"/>
			<xsl:with-param name="regexp" select="'^1$'" />
			<xsl:with-param name="descripcion" select="concat('Error en la linea:', position(), ', INFO')"/>
		</xsl:call-template>
		<!-- El valor del Tag UBL no debe repetirse en el InvoiceLine ERROR 2752 -->
		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'2752'"/>
			<xsl:with-param name="node" select="cbc:ID"/>
			<xsl:with-param name="expresion" select="count(key('by-invoiceLine-id', number(cbc:ID))) > 1"/>
			<xsl:with-param name="descripcion" select="concat('Error en la linea:', position(), ', INFO')"/>
		</xsl:call-template>
		<xsl:call-template name="existAndRegexpValidateElement">
			<xsl:with-param name="errorCodeNotExist" select="'3599'"/>
			<xsl:with-param name="errorCodeValidate" select="'3601'"/>
			<xsl:with-param name="node" select="cac:Item/cac:CatalogueItemIdentification/cbc:ID"/>
			<xsl:with-param name="regexp" select="'^(1|2|3|4)$'" />
			<xsl:with-param name="descripcion" select="concat('Error en la linea:', position(), ', INFO')"/>
		</xsl:call-template>
		<xsl:call-template name="existAndValidateValueTwoDecimal">
			<xsl:with-param name="errorCodeNotExist" select="'2370'"/>
			<xsl:with-param name="errorCodeValidate" select="'2370'"/>
			<xsl:with-param name="node" select="cbc:LineExtensionAmount"/>
			<xsl:with-param name="isGreaterCero" select="false()"/>
		</xsl:call-template>
		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'2337'"/>
			<xsl:with-param name="node" select="cbc:LineExtensionAmount/@currencyID"/>
			<xsl:with-param name="expresion" select="cbc:LineExtensionAmount/@currencyID != $monedaComprobante"/>
		</xsl:call-template>
	</xsl:template>
	<xsl:template match="cac:InvoiceLine" mode="adicionales">
		<xsl:param name="root"/>
		<xsl:variable name="monedaComprobante" select="$root/cbc:DocumentCurrencyCode"/>
		<xsl:variable name="nroLinea" select="position()" />
		<xsl:if test="cac:OriginatorParty/cac:PartyIdentification/cbc:ID/@schemeID">
			<xsl:call-template name="existAndRegexpValidateElement">
				<xsl:with-param name="errorCodeValidate" select="'3592'"/>
				<xsl:with-param name="node" select="cac:OriginatorParty/cac:PartyIdentification/cbc:ID/@schemeID"/>
				<xsl:with-param name="regexp" select="'^(1|2|3)$'"/>
				<xsl:with-param name="isError" select="true()"/>
				<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ', INFO')"/>
			</xsl:call-template>
		</xsl:if>
		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4256'"/>
			<xsl:with-param name="node" select="cac:OriginatorParty/cac:PartyIdentification/cbc:ID/@schemeAgencyName"/>
			<xsl:with-param name="regexp" select="'^(PE:SUNAT)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ', INFO')"/>
		</xsl:call-template>
		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4255'"/>
			<xsl:with-param name="node" select="cac:OriginatorParty/cac:PartyIdentification/cbc:ID/@schemeName"/>
			<xsl:with-param name="regexp" select="'^(Tipos de identificacion)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ', INFO')"/>
		</xsl:call-template>
		<xsl:if test="cac:OriginatorParty/cac:PartyIdentification/cbc:ID">
			<xsl:call-template name="validateAlfanumericWithoutWhitespacesIfExistsXSLT1">
				<xsl:with-param name="errorCodeValidate" select="'4084'"/>
				<xsl:with-param name="minCharacters" select="3"/>
				<xsl:with-param name="maxCharacters" select="50"/>
				<xsl:with-param name="node" select="cac:OriginatorParty/cac:PartyIdentification/cbc:ID" />
				<xsl:with-param name="isError" select ="false()"/>
			</xsl:call-template>
		</xsl:if>
		<xsl:if test="cac:OriginatorParty/cac:PartyIdentification/cbc:ID/@schemeID ='1'">
			<xsl:call-template name="regexpValidateElementIfExist">
				<xsl:with-param name="errorCodeValidate" select="'2677'"/>
				<xsl:with-param name="node" select="cac:OriginatorParty/cac:PartyIdentification/cbc:ID"/>
				<xsl:with-param name="regexp" select="'^[\d]{11}$'"/>
				<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ', INFO')"/>
			</xsl:call-template>
		</xsl:if>
		<xsl:apply-templates select="cac:Item/cac:AdditionalItemProperty">
			<xsl:with-param name="root" select="$root"/>
			<xsl:with-param name="nroLinea" select="$nroLinea"/>
		</xsl:apply-templates>
	</xsl:template>
	<xsl:template match="cac:Item/cac:AdditionalItemProperty">
		<xsl:call-template name="existElementV2">
			<xsl:with-param name="errorCodeNotExist" select="'4235'" />
			<xsl:with-param name="node" select="cbc:Name" />
			<xsl:with-param name="isError" select="false()" />
			<xsl:with-param name="descripcion" select="concat('Error en la linea:', $nroLinea, ' (', position(), '), Concepto:', string(cbc:NameCode), ' , INFO')"/>
		</xsl:call-template>
		<xsl:if test="cbc:Value">
			<xsl:call-template name="existElementV2">
				<xsl:with-param name="errorCodeNotExist" select="'3590'" />
				<xsl:with-param name="node" select="cbc:NameCode" />
				<xsl:with-param name="isError" select="true()" />
				<xsl:with-param name="descripcion" select="concat('Error en la linea:', $nroLinea, ' (', position(), '), Concepto:', string(cbc:NameCode), ' , INFO')"/>
			</xsl:call-template>
		</xsl:if>
		<xsl:if test="cac:UsabilityPeriod/cbc:StartDate">
			<xsl:call-template name="existElementV2">
				<xsl:with-param name="errorCodeNotExist" select="'3590'" />
				<xsl:with-param name="node" select="cbc:NameCode" />
				<xsl:with-param name="isError" select="true()" />
				<xsl:with-param name="descripcion" select="concat('Error en la linea:', $nroLinea, ' (', position(), '), Concepto:', string(cbc:NameCode), ' , INFO')"/>
			</xsl:call-template>
		</xsl:if>
		<xsl:if test="cbc:NameCode[text()='1000']">
			<xsl:call-template name="existElementV2">
				<xsl:with-param name="errorCodeNotExist" select="'3593'"/>
				<xsl:with-param name="node" select="cbc:Value"/>
				<xsl:with-param name="descripcion" select="concat('Error en la linea:', $nroLinea, ' (', position(), '), Concepto:', string(cbc:NameCode), ' , INFO')"/>
			</xsl:call-template>
			<xsl:call-template name="regexpValidateElementIfExist">
				<xsl:with-param name="errorCodeValidate" select="'4470'"/>
				<xsl:with-param name="node" select="cbc:Value"/>
				<xsl:with-param name="regexp" select="'^[a-zA-Z0-9ñÑ]{2,4}$'"/>
				<xsl:with-param name="isError" select ="false()"/>
				<xsl:with-param name="descripcion" select="concat('Error en la linea:', $nroLinea, ' (', position(), '), Concepto:', string(cbc:NameCode), ' , INFO')"/>
			</xsl:call-template>
		</xsl:if>
		<xsl:if test="cbc:NameCode[text()='1001']">
			<xsl:call-template name="existElementV2">
				<xsl:with-param name="errorCodeNotExist" select="'3598'"/>
				<xsl:with-param name="node" select="cbc:Value"/>
				<xsl:with-param name="descripcion" select="concat('Error en la linea:', $nroLinea, ' (', position(), '), Concepto:', string(cbc:NameCode), ' , INFO')"/>
			</xsl:call-template>
			<xsl:call-template name="regexpValidateElementIfExist">
				<xsl:with-param name="errorCodeValidate" select="'4471'"/>
				<xsl:with-param name="node" select="cbc:Value"/>
				<xsl:with-param name="regexp" select="'^[a-zA-Z0-9ñÑ]{3,13}$'"/>
				<xsl:with-param name="isError" select ="false()"/>
				<xsl:with-param name="descripcion" select="concat('Error en la linea:', $nroLinea, ' (', position(), '), Concepto:', string(cbc:NameCode), ' , INFO')"/>
			</xsl:call-template>
		</xsl:if>
		<xsl:if test="cbc:NameCode[text()='1002']">
			<xsl:call-template name="existElementV2">
				<xsl:with-param name="errorCodeNotExist" select="'3600'"/>
				<xsl:with-param name="node" select="cbc:Value"/>
				<xsl:with-param name="descripcion" select="concat('Error en la linea:', $nroLinea, ' (', position(), '), Concepto:', string(cbc:NameCode), ' , INFO')"/>
			</xsl:call-template>
			<xsl:call-template name="validateStrictAlfanumericIfExistsXSLT1">
				<xsl:with-param name="errorCodeValidate" select="'4472'"/>
				<xsl:with-param name="minCharacters" select="3"/>
				<xsl:with-param name="maxCharacters" select="10"/>
				<xsl:with-param name="node" select="cbc:Value" />
				<xsl:with-param name="isError" select ="false()"/>
			</xsl:call-template>
		</xsl:if>
		<xsl:if test="cbc:NameCode[text()='1003']">
			<xsl:call-template name="existElementV2">
				<xsl:with-param name="errorCodeNotExist" select="'3602'"/>
				<xsl:with-param name="node" select="cac:UsabilityPeriod/cbc:StartDate"/>
				<xsl:with-param name="descripcion" select="concat('Error en la linea:', $nroLinea, ' (', position(), '), Concepto:', string(cbc:NameCode), ' , INFO')"/>
			</xsl:call-template>
			<xsl:call-template name="regexpValidateElementIfExist">
				<xsl:with-param name="errorCodeValidate" select="'4280'"/>
				<xsl:with-param name="node" select="cac:UsabilityPeriod/cbc:StartDate"/>
				<xsl:with-param name="regexp" select="'^(19|20)\d{2}-(0[1-9]|1[0-2])-(0[1-9]|[12]\d|3[01])$'"/>
				<xsl:with-param name="isError" select ="false()"/>
				<xsl:with-param name="descripcion" select="concat('Error en la linea:', $nroLinea, ' (', position(), '), Concepto:', string(cbc:NameCode), ' , INFO')"/>
			</xsl:call-template>
		</xsl:if>
		<xsl:if test="cbc:NameCode[text()='1004']">
			<xsl:call-template name="existElementV2">
				<xsl:with-param name="errorCodeNotExist" select="'3603'"/>
				<xsl:with-param name="node" select="cbc:Value"/>
				<xsl:with-param name="descripcion" select="concat('Error en la linea:', $nroLinea, ' (', position(), '), Concepto:', string(cbc:NameCode), ' , INFO')"/>
			</xsl:call-template>
			<xsl:if test="cbc:Value">
				<xsl:call-template name="existElementV2">
					<xsl:with-param name="errorCodeNotExist" select="'3590'" />
					<xsl:with-param name="node" select="cbc:NameCode" />
					<xsl:with-param name="isError" select="true()" />
					<xsl:with-param name="descripcion" select="concat('Error en la linea:', $nroLinea, ' (', position(), '), Concepto:', string(cbc:NameCode), ' , INFO')"/>
				</xsl:call-template>
			</xsl:if>
			<xsl:call-template name="regexpValidateElementIfExist">
				<xsl:with-param name="errorCodeValidate" select="'4473'"/>
				<xsl:with-param name="node" select="cbc:Value"/>
				<xsl:with-param name="regexp" select="'^[a-zA-Z0-9ñÑ]{3,50}$'"/>
				<xsl:with-param name="isError" select ="false()"/>
				<xsl:with-param name="descripcion" select="concat('Error en la linea:', $nroLinea, ' (', position(), '), Concepto:', string(cbc:NameCode), ' , INFO')"/>
			</xsl:call-template>
		</xsl:if>
	</xsl:template>
</xsl:stylesheet>