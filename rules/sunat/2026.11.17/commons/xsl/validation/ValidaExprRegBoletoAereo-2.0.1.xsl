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

	<!-- key Numero de lineas duplicados fin -->
	<xsl:key name="by-invoiceLine-id" match="*[local-name()='Invoice']/cac:InvoiceLine" use="number(cbc:ID)"/>

	<!-- key tributos duplicados por linea -->
	<xsl:key name="by-tributos-in-line" match="cac:InvoiceLine/cac:TaxTotal/cac:TaxSubtotal" use="concat(cac:TaxCategory/cac:TaxScheme/cbc:ID,'-', ../../cbc:ID)"/>

	<!-- key tributos duplicados por cabecera -->
	<xsl:key name="by-tributos-in-root" match="*[local-name()='Invoice']/cac:TaxTotal/cac:TaxSubtotal" use="cac:TaxCategory/cac:TaxScheme/cbc:ID"/>

	<xsl:template match="/*">

		<!-- =========================================================================================================================================== Variables ===========================================================================================================================================
		-->
		<xsl:variable name="nombreArchivo" select="dp:variable('var://context/cpe/nombreArchivoEnviado')"/>
		<xsl:variable name="numeroRuc" select="substring($nombreArchivo, 1, 11)"/>
		<xsl:variable name="tipoComprobante" select="substring($nombreArchivo, 13, 2)"/>
		<xsl:variable name="numeroSerie" select="substring($nombreArchivo, 16, 4)"/>
		<xsl:variable name="numeroComprobante" select="substring-before(substring($nombreArchivo, 21), '.')"/>
		<xsl:variable name="cbcUBLVersionID" select="cbc:UBLVersionID"/>
		<xsl:variable name="cbcCustomizationID" select="cbc:CustomizationID"/>
		<xsl:variable name="monedaComprobante" select="cbc:DocumentCurrencyCode/text()"/>

		<xsl:variable name="descuentosGlobalesNOAfectaBI" select="sum(cac:AllowanceCharge[cbc:AllowanceChargeReasonCode[text() = '03']]/cbc:Amount)"/>
		<xsl:variable name="descuentosxLineaNOAfectaBI" select="sum(cac:InvoiceLine/cac:AllowanceCharge[cbc:AllowanceChargeReasonCode[text() = '01']]/cbc:Amount)"/>
		<xsl:variable name="totalDescuentos" select="sum(cac:LegalMonetaryTotal/cbc:AllowanceTotalAmount)"/>
		<xsl:variable name="totalDescuentosCalculado" select="$descuentosGlobalesNOAfectaBI + $descuentosxLineaNOAfectaBI"/>

		<xsl:variable name="cargosxLineaNOAfectaBI" select="sum(cac:InvoiceLine/cac:AllowanceCharge[cbc:AllowanceChargeReasonCode[text() = '48']]/cbc:Amount)"/>
		<xsl:variable name="cargosGlobalesNOAfectaBI" select="sum(cac:AllowanceCharge[cbc:AllowanceChargeReasonCode[text() = '50']]/cbc:Amount)"/>
		<xsl:variable name="totalCargos" select="sum(cac:LegalMonetaryTotal/cbc:ChargeTotalAmount)"/>
		<xsl:variable name="totalCargosCalculado" select="$cargosGlobalesNOAfectaBI + $cargosxLineaNOAfectaBI"/>

		<xsl:variable name="totalServicioExonerado" select="sum(cac:TaxTotal/cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '9997']]/cbc:TaxableAmount)" />

		<xsl:variable name="totalServicioInafecto" select="sum(cac:TaxTotal/cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '9998']]/cbc:TaxableAmount)" />

		<xsl:variable name="totalServicioAfecto" select="sum(cac:TaxTotal/cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '1000']]/cbc:TaxableAmount)" />
		<xsl:variable name="totalServicioGravadoxLinea" select="sum(cac:InvoiceLine[cac:TaxTotal/cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '1000']]/cbc:TaxableAmount &gt; 0]/cbc:LineExtensionAmount)"/>

		<xsl:variable name="SumatoriaIGV" select="sum(cac:TaxTotal/cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '1000']]/cbc:TaxAmount)" />
		<xsl:variable name="SumatoriaOtrosTributos" select="sum(cac:TaxTotal/cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '9999']]/cbc:TaxAmount)" />


		<xsl:variable name="totalServicio" select="sum(cac:LegalMonetaryTotal/cbc:PayableAmount)"/>
		<xsl:variable name="totalServicioCalculado" select="round(($totalServicioAfecto + $totalServicioExonerado + $totalServicioInafecto + $SumatoriaIGV + $SumatoriaOtrosTributos + $totalCargos - $totalDescuentos)*100) div 100"/>

		<xsl:variable name="tasa_igv">
			<xsl:call-template name="getCurrentTaxRate">
				<xsl:with-param name="id" select="'010101'"/>
				<xsl:with-param name="fecha" select="cbc:IssueDate"/>
				<xsl:with-param name="catalogo" select="'tasas'"/>
			</xsl:call-template>
		</xsl:variable>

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
			<xsl:with-param name="node" select="cbc:CustomizationID/@schemeAgencyName"/>
			<xsl:with-param name="regexp" select="'^(PE:SUNAT)$'"/>
			<xsl:with-param name="isError" select="false()"/>
		</xsl:call-template>



		<!-- Numeracion, conformada por serie y numero de orden -->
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

		<!-- Numeracion, conformada por serie y numero correlativo -->
		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'1089'"/>
			<xsl:with-param name="node" select="cbc:ID"/>
			<xsl:with-param name="regexp" select="'^[M][A-Z0-9]{3}-[0-9]{1,15}?$'"/>
		</xsl:call-template>
		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'1089'" />
			<xsl:with-param name="node" select="cbc:ID" />
			<xsl:with-param name="expresion" select="number(substring(cbc:ID, 6)) = 0" />
		</xsl:call-template>

		<!-- Tipo de documento -->
		<!-- cbc:InvoiceTypeCode No existe el Tag UBL ERROR 1004-->
		<!-- El valor del Tag UBL es diferente al tipo de documento del archivo ERROR 1003 -->
		<xsl:call-template name="existElement">
			<xsl:with-param name="errorCodeNotExist" select="'1004'"/>
			<xsl:with-param name="node" select="cbc:InvoiceTypeCode"/>
		</xsl:call-template>

		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'1003'" />
			<xsl:with-param name="node" select="cbc:InvoiceTypeCode" />
			<xsl:with-param name="expresion" select="$tipoComprobante != '05' or cbc:InvoiceTypeCode != '05'" />
			<!--xsl:with-param name="descripcion" select="concat('Error en la linea: ', position(), '. ')"/-->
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
			<xsl:with-param name="errorCodeValidate" select="'3088'"/>
			<xsl:with-param name="idCatalogo" select="cbc:DocumentCurrencyCode"/>
			<xsl:with-param name="catalogo" select="'02'"/>
		</xsl:call-template>

		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'2338'" />
			<xsl:with-param name="node" select="descendant::*[@currencyID != $monedaComprobante]/@currencyID" />
			<xsl:with-param name="expresion" select="descendant::*[@currencyID != $monedaComprobante]" />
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

		<!-- Medio de pago -->
		<xsl:if test="cac:PaymentMeans/cbc:PaymentMeansCode != ''">
			<xsl:call-template name="findElementInCatalog">
				<xsl:with-param name="errorCodeValidate" select="'3174'"/>
				<xsl:with-param name="idCatalogo" select="cac:PaymentMeans/cbc:PaymentMeansCode"/>
				<xsl:with-param name="catalogo" select="'59'"/>
			</xsl:call-template>
		</xsl:if>

		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4252'"/>
			<xsl:with-param name="node" select="cac:PaymentMeans/cbc:PaymentMeansCode/@listName"/>
			<xsl:with-param name="regexp" select="'^(Medio de pago)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
		</xsl:call-template>

		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4251'"/>
			<xsl:with-param name="node" select="cac:PaymentMeans/cbc:PaymentMeansCode/@listAgencyName"/>
			<xsl:with-param name="regexp" select="'^(PE:SUNAT)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
		</xsl:call-template>

		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4253'"/>
			<xsl:with-param name="node" select="cac:PaymentMeans/cbc:PaymentMeansCode/@listURI"/>
			<xsl:with-param name="regexp" select="'^(urn:pe:gob:sunat:cpe:see:gem:catalogos:catalogo59)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
		</xsl:call-template>

		<!-- Nro de autorizacion de la transaccion y el sistema de tarjeta de credito y/o debito -->
		<xsl:if test="cac:PaymentMeans/cbc:PaymentID != ''">
			<xsl:call-template name="regexpValidateElementIfExist">
				<xsl:with-param name="errorCodeValidate" select="'3578'"/>
				<xsl:with-param name="node" select="cac:PaymentMeans/cbc:PaymentID"/>
				<xsl:with-param name="regexp" select="'^[a-zA-Z0-9-]{1,30}$'"/>
				<!--Alfanumerico, no incluye acentos-->
				<xsl:with-param name="descripcion" select="'Sistema - Numero de tarjeta - Formato invalido'"/>
			</xsl:call-template>
		</xsl:if>

		<!-- Codigo de reserva o numero de reserva -->
		<xsl:call-template name="existAndRegexpValidateElement">
			<xsl:with-param name="errorCodeNotExist" select="'3580'"/>
			<xsl:with-param name="errorCodeValidate" select="'3576'"/>
			<xsl:with-param name="node" select="cac:OriginatorDocumentReference/cbc:ID"/>
			<xsl:with-param name="regexp" select="'^[a-zA-Z0-9]{1,10}$'"/>
			<!--Alfanumerico, no incluye acentos-->
			<xsl:with-param name="descripcion" select="'Codigo de reserva - Formato invalido'"/>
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
			<xsl:with-param name="numeroRuc" select="$numeroRuc"/>
		</xsl:apply-templates>
		<!--
        ===========================================================================================================================================
        Fin Datos del Emisor
        ===========================================================================================================================================
        -->

		<!--
        ===========================================================================================================================================
        Datos del cliente o receptor
        ===========================================================================================================================================
        -->
		<xsl:apply-templates select="cac:AccountingCustomerParty"/>
		<!--
        ===========================================================================================================================================
        Fin Datos del cliente o receptor
        ===========================================================================================================================================
        -->

		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'3575'" />
			<xsl:with-param name="node" select="cac:InvoiceLine/cac:Item/cac:AdditionalItemProperty/cbc:NameCode" />
			<xsl:with-param name="expresion" select="count(cac:InvoiceLine/cac:Item/cac:AdditionalItemProperty/cbc:NameCode[text() = '1111']) &lt; 1" />
			<xsl:with-param name="descripcion" select="'Debe consignar Tipo de Boleto'"/>
		</xsl:call-template>

		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'3575'" />
			<xsl:with-param name="node" select="cac:InvoiceLine/cac:Item/cac:AdditionalItemProperty/cbc:NameCode" />
			<xsl:with-param name="expresion" select="count(cac:InvoiceLine/cac:Item/cac:AdditionalItemProperty/cbc:NameCode[text() = '1112']) &lt; 1" />
			<xsl:with-param name="descripcion" select="'Debe consignar Numero de Boleto'"/>
		</xsl:call-template>

		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'3575'" />
			<xsl:with-param name="node" select="cac:InvoiceLine/cac:Item/cac:AdditionalItemProperty/cbc:NameCode" />
			<xsl:with-param name="expresion" select="count(cac:InvoiceLine/cac:Item/cac:AdditionalItemProperty/cbc:NameCode[text() = '1113']) &lt; 1" />
			<xsl:with-param name="descripcion" select="'Debe consignar Itinerario'"/>
		</xsl:call-template>


		<!--
        ===========================================================================================================================================
        Datos del detalle
        ===========================================================================================================================================
        -->
		<xsl:apply-templates select="cac:InvoiceLine">
			<xsl:with-param name="root" select="."/>
			<xsl:with-param name="tasa_igv" select="$tasa_igv"/>
		</xsl:apply-templates>
		<!--
        ===========================================================================================================================================
        Fin Datos del detalle
        ===========================================================================================================================================
        -->

		<!--
        ===========================================================================================================================================
        Totales del comprobante
        ===========================================================================================================================================
        -->

		<!--  Debe existir un bloque TaxTotal -->
		<xsl:call-template name="existElement">
			<xsl:with-param name="errorCodeNotExist" select="'2956'" />
			<xsl:with-param name="node" select="cac:TaxTotal" />
		</xsl:call-template>

		<!--  Solo debe existir un bloque TaxTotal -->
		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'3024'" />
			<xsl:with-param name="node" select="cac:TaxTotal/cbc:TaxAmount" />
			<xsl:with-param name="expresion" select="count(cac:TaxTotal) &gt; 1" />
		</xsl:call-template>

		<xsl:apply-templates select="cac:TaxTotal" mode="cabecera">
			<xsl:with-param name="root" select="."/>
			<xsl:with-param name="tasa_igv" select="$tasa_igv"/>
		</xsl:apply-templates>
		<!--
        ===========================================================================================================================================
        Fin Totales del comprobante
        ===========================================================================================================================================
        -->

		<!-- Cargos y descuentos de la cabecera -->
		<xsl:apply-templates select="cac:AllowanceCharge" mode="cabecera">
			<xsl:with-param name="root" select="."/>
		</xsl:apply-templates>

		<!-- Total descuentos -->
		<xsl:call-template name="validateValueTwoDecimalIfExist">
			<xsl:with-param name="errorCodeValidate" select="'2065'"/>
			<xsl:with-param name="node" select="cac:LegalMonetaryTotal/cbc:AllowanceTotalAmount"/>
			<xsl:with-param name="isGreaterCero" select="false()"/>
		</xsl:call-template>

		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'3300'" />
			<xsl:with-param name="node" select="cac:LegalMonetaryTotal/cbc:AllowanceTotalAmount" />
			<xsl:with-param name="expresion" select="($totalDescuentos + 1 ) &lt; $totalDescuentosCalculado or ($totalDescuentos - 1) &gt; $totalDescuentosCalculado" />
		</xsl:call-template>

		<!-- Total cargos -->
		<xsl:call-template name="validateValueTwoDecimalIfExist">
			<xsl:with-param name="errorCodeValidate" select="'2064'"/>
			<xsl:with-param name="node" select="cac:LegalMonetaryTotal/cbc:ChargeTotalAmount"/>
			<xsl:with-param name="isGreaterCero" select="false()"/>
		</xsl:call-template>

		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'3301'" />
			<xsl:with-param name="node" select="cac:LegalMonetaryTotal/cbc:ChargeTotalAmount" />
			<xsl:with-param name="expresion" select="($totalCargos + 1 ) &lt; $totalCargosCalculado or ($totalCargos - 1) &gt; $totalCargosCalculado" />
		</xsl:call-template>

		<!-- Importe total del servicio -->
		<xsl:call-template name="validateValueTwoDecimalIfExist">
			<xsl:with-param name="errorCodeValidate" select="'2062'"/>
			<xsl:with-param name="node" select="cac:LegalMonetaryTotal/cbc:PayableAmount"/>
			<xsl:with-param name="isGreaterCero" select="false()"/>
		</xsl:call-template>

		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'3280'" />
			<xsl:with-param name="node" select="cac:LegalMonetaryTotal/cbc:PayableAmount" />
			<xsl:with-param name="expresion" select="($totalServicio + 1 ) &lt; $totalServicioCalculado or ($totalServicio - 1) &gt; $totalServicioCalculado" />
		</xsl:call-template>

		<!-- TUUA -->
		<xsl:call-template name="existAndValidateValueTwoDecimal">
			<xsl:with-param name="errorCodeNotExist" select="'3573'"/>
			<xsl:with-param name="errorCodeValidate" select="'3574'"/>
			<xsl:with-param name="node" select="cac:WithholdingTaxTotal/cbc:TaxAmount"/>
			<xsl:with-param name="isGreaterCero" select="false()"/>
		</xsl:call-template>

		<!--
        ===========================================================================================================================================
        Informacion Adicional
        ===========================================================================================================================================
        -->

		<!--
        ===========================================================================================================================================
        Fin Informacion Adicional
        ===========================================================================================================================================
        -->

		<!-- Retornamos el comprobante al flujo necesario para lotes -->
		<xsl:copy-of select="."/>

	</xsl:template>

	<!--
    ===========================================================================================================================================
    *******************************************************************************************************************************************
    															TEMPLATES
    *******************************************************************************************************************************************
    ===========================================================================================================================================
    -->

	<!-- ===========================================================================================================================================
	============================================ Template cac:AccountingSupplierParty =========================================================
	===========================================================================================================================================
	-->
	<!-- [[[ Datos del Emisor ]]] -->
	<xsl:template match="cac:AccountingSupplierParty">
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

		<!-- Tipo y numero de documento del agente de ventas  -->
		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'3566'"/>
			<xsl:with-param name="node" select="cac:Party/cac:AgentParty/cac:PartyIdentification"/>
			<xsl:with-param name="expresion" select="count(cac:Party/cac:AgentParty/cac:PartyIdentification) &gt; 1"/>
		</xsl:call-template>

		<xsl:variable name="tipoDocAge" select="cac:Party/cac:AgentParty/cac:PartyIdentification/cbc:ID/@schemeID"/>
		<xsl:variable name="numDocAge" select="cac:Party/cac:AgentParty/cac:PartyIdentification/cbc:ID"/>

		<xsl:if test="$tipoDocAge and $tipoDocAge != '' and $tipoDocAge != ' ' and $tipoDocAge !='-'">
			<xsl:if test="$numDocAge='' or $numDocAge=' ' or $numDocAge='-'">
				<xsl:call-template name="isTrueExpresion">
					<xsl:with-param name="errorCodeValidate" select="'3577'"/>
					<xsl:with-param name="node" select="cac:Party/cac:AgentParty/cac:PartyIdentification/cbc:ID"/>
					<xsl:with-param name="expresion" select="true()"/>
				</xsl:call-template>
			</xsl:if>

			<xsl:call-template name="regexpValidateElementIfExist">
				<xsl:with-param name="errorCodeValidate" select="'2489'"/>
				<xsl:with-param name="node" select="cac:Party/cac:AgentParty/cac:PartyIdentification/cbc:ID/@schemeID"/>
				<xsl:with-param name="regexp" select="'^(6|A)$'"/>
				<xsl:with-param name="descripcion" select="'Tipo de documento del agente invalido'"/>
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="$numDocAge and $numDocAge != '' and $numDocAge != ' ' and $numDocAge !='-'">
			<xsl:if test="not($tipoDocAge) or $tipoDocAge='' or $tipoDocAge=' ' or $tipoDocAge='-'">
				<xsl:call-template name="isTrueExpresion">
					<xsl:with-param name="errorCodeValidate" select="'3577'"/>
					<xsl:with-param name="node" select="cac:Party/cac:AgentParty/cac:PartyIdentification/cbc:ID/@schemeID"/>
					<xsl:with-param name="expresion" select="true()"/>
				</xsl:call-template>
			</xsl:if>
			<xsl:if test="$tipoDocAge ='A'">
				<xsl:choose>
					<xsl:when test="string-length($numDocAge) &gt; 20 or string-length($numDocAge) &lt; 3 ">
						<xsl:call-template name="isTrueExpresionIfExist">
							<xsl:with-param name="errorCodeValidate" select="'3572'" />
							<xsl:with-param name="node" select="cac:Party/cac:AgentParty/cac:PartyIdentification/cbc:ID" />
							<xsl:with-param name="expresion" select="true()" />
							<xsl:with-param name="descripcion" select="'Numero de documento del agente - Longitud invalida'"/>
						</xsl:call-template>
					</xsl:when>
					<xsl:otherwise>
						<xsl:call-template name="regexpValidateElementIfExist">
							<xsl:with-param name="errorCodeValidate" select="'3572'"/>
							<xsl:with-param name="node" select="cac:Party/cac:AgentParty/cac:PartyIdentification/cbc:ID"/>
							<xsl:with-param name="regexp" select="'^(?=.{3,}$)\S[^\r\n\t\f]*\S$'"/>
							<xsl:with-param name="descripcion" select="'Numero de documento del agente - Formato invalido'"/>
						</xsl:call-template>
					</xsl:otherwise>
				</xsl:choose>
			</xsl:if>

			<xsl:if test="$tipoDocAge ='6'">
				<xsl:call-template name="regexpValidateElementIfExist">
					<xsl:with-param name="errorCodeValidate" select="'3572'"/>
					<xsl:with-param name="node" select="cac:Party/cac:AgentParty/cac:PartyIdentification/cbc:ID"/>
					<xsl:with-param name="regexp" select="'^[\d]{11}$'"/>
					<xsl:with-param name="descripcion" select="'Numero de documento del agente - Formato invalido'"/>
				</xsl:call-template>
			</xsl:if>
		</xsl:if>



	</xsl:template>
	<!-- ===========================================================================================================================================
	=========================================== Fin Template cac:AccountingSupplierParty ======================================================
	===========================================================================================================================================
	-->

	<!-- ===========================================================================================================================================
	=========================================== Template cac:AccountingCustomerParty ===========================================
	===========================================================================================================================================
	-->
	<!-- [[[ Datos del Receptor ]]] -->
	<xsl:template match="cac:AccountingCustomerParty">

		<!-- [[[ Datos del Pasajero ]]] -->
		<!-- Numero de documento -->
		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'3090'"/>
			<xsl:with-param name="node" select="cac:Party/cac:PartyIdentification"/>
			<xsl:with-param name="expresion" select="count(cac:Party/cac:PartyIdentification) &gt; 1"/>
		</xsl:call-template>

		<xsl:variable name="tipoDoc" select="cac:Party/cac:PartyIdentification/cbc:ID/@schemeID"/>
		<xsl:variable name="numDoc" select="cac:Party/cac:PartyIdentification/cbc:ID"/>

		<xsl:if test="$tipoDoc and $tipoDoc != '' and $tipoDoc != ' ' and $tipoDoc !='-'">
			<xsl:if test="not($numDoc) or $numDoc='' or $numDoc=' ' or $numDoc='-'">
				<xsl:call-template name="isTrueExpresion">
					<xsl:with-param name="errorCodeValidate" select="'3582'"/>
					<xsl:with-param name="node" select="cac:Party/cac:PartyIdentification"/>
					<xsl:with-param name="expresion" select="true()"/>
				</xsl:call-template>
			</xsl:if>

			<xsl:call-template name="regexpValidateElementIfExist">
				<xsl:with-param name="errorCodeValidate" select="'3581'"/>
				<xsl:with-param name="node" select="cac:Party/cac:PartyIdentification/cbc:ID/@schemeID"/>
				<xsl:with-param name="regexp" select="'^[^60D]$'"/>
				<!-- El valor NO es: 6, 0, D -->
				<xsl:with-param name="descripcion" select="'Tipo de documento del pasajero invalido'"/>
			</xsl:call-template>

			<xsl:call-template name="findElementInCatalog">
				<xsl:with-param name="errorCodeValidate" select="'3581'"/>
				<xsl:with-param name="catalogo" select="'06'"/>
				<xsl:with-param name="idCatalogo" select="cac:Party/cac:PartyIdentification/cbc:ID/@schemeID"/>
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="$tipoDoc ='1'">
			<xsl:call-template name="regexpValidateElementIfExist">
				<xsl:with-param name="errorCodeValidate" select="'2801'"/>
				<xsl:with-param name="node" select="cac:Party/cac:PartyIdentification/cbc:ID"/>
				<xsl:with-param name="regexp" select="'^[\d]{8}$'"/>
				<xsl:with-param name="descripcion" select="'Numero de documento del pasajero - Formato invalido'"/>
			</xsl:call-template>
		</xsl:if>


		<xsl:if test="$numDoc and $numDoc != '' and $numDoc != ' ' and $numDoc !='-'">
			<xsl:if test="not($tipoDoc) or $tipoDoc='' or $tipoDoc=' ' or $tipoDoc='-'">
				<xsl:call-template name="isTrueExpresion">
					<xsl:with-param name="errorCodeValidate" select="'3582'"/>
					<xsl:with-param name="node" select="cac:Party/cac:PartyIdentification"/>
					<xsl:with-param name="expresion" select="true()"/>
				</xsl:call-template>
			</xsl:if>

			<xsl:if test="$tipoDoc = '4' or $tipoDoc = '7' or $tipoDoc = 'A' or $tipoDoc = 'B' or $tipoDoc = 'C' or $tipoDoc = 'E' or $tipoDoc = 'F' or $tipoDoc = 'G' or $tipoDoc = 'H'">
				<xsl:choose>
					<xsl:when test="string-length(cac:Party/cac:PartyIdentification/cbc:ID) &gt; 15 or string-length(cac:Party/cac:PartyIdentification/cbc:ID) &lt; 1 ">
						<xsl:call-template name="isTrueExpresionIfExist">
							<xsl:with-param name="errorCodeValidate" select="'2802'" />
							<xsl:with-param name="node" select="cac:Party/cac:PartyIdentification/cbc:ID" />
							<xsl:with-param name="expresion" select="true()" />
							<xsl:with-param name="descripcion" select="'Numero de documento del pasajero - Longitud invalida'"/>
						</xsl:call-template>
					</xsl:when>
					<xsl:otherwise>
						<xsl:call-template name="regexpValidateElementIfExist">
							<xsl:with-param name="errorCodeValidate" select="'2802'"/>
							<xsl:with-param name="node" select="cac:Party/cac:PartyIdentification/cbc:ID"/>
							<xsl:with-param name="regexp" select="'^(?!\s*$)[^\s]{0,}$'"/>
							<xsl:with-param name="descripcion" select="'Numero de documento del pasajero - Formato invalido'"/>
						</xsl:call-template>
					</xsl:otherwise>
				</xsl:choose>
			</xsl:if>
		</xsl:if>

		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4255'"/>
			<xsl:with-param name="node" select="cac:Party/cac:PartyIdentification/cbc:ID/@schemeName"/>
			<xsl:with-param name="regexp" select="'^(Documento de Identidad)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
		</xsl:call-template>

		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4256'"/>
			<xsl:with-param name="node" select="cac:Party/cac:PartyIdentification/cbc:ID/@schemeAgencyName"/>
			<xsl:with-param name="regexp" select="'^(PE:SUNAT)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
		</xsl:call-template>

		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4257'"/>
			<xsl:with-param name="node" select="cac:Party/cac:PartyIdentification/cbc:ID/@schemeURI"/>
			<xsl:with-param name="regexp" select="'^(urn:pe:gob:sunat:cpe:see:gem:catalogos:catalogo06)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
		</xsl:call-template>

		<!-- Apellidos y nombres o denominacion del pasajero -->
		<xsl:call-template name="existElement">
			<xsl:with-param name="errorCodeNotExist" select="'3569'"/>
			<xsl:with-param name="node" select="cac:Party/cac:PartyLegalEntity/cbc:RegistrationName"/>
		</xsl:call-template>

		<xsl:choose>
			<xsl:when test="string-length(cac:Party/cac:PartyLegalEntity/cbc:RegistrationName) &gt; 250 or string-length(cac:Party/cac:PartyLegalEntity/cbc:RegistrationName) &lt; 3 ">
				<xsl:call-template name="regexpValidateElementIfExist">
					<xsl:with-param name="errorCodeValidate" select="'2022'"/>
					<xsl:with-param name="node" select="cac:Party/cac:PartyLegalEntity/cbc:RegistrationName" />
					<xsl:with-param name="regexp" select="true()" />
					<xsl:with-param name="descripcion" select="'Nombre del pasajero - Longitud invalida'"/>
				</xsl:call-template>
			</xsl:when>

			<xsl:when test="string-length(translate(cac:Party/cac:PartyLegalEntity/cbc:RegistrationName,' ','')) = 0 ">
				<xsl:call-template name="isTrueExpresion">
					<xsl:with-param name="errorCodeValidate" select="'2022'"/>
					<xsl:with-param name="node" select="cac:Party/cac:PartyLegalEntity/cbc:RegistrationName" />
					<xsl:with-param name="expresion" select="true()" />
					<xsl:with-param name="descripcion" select="'Nombre del pasajero - Solo espacios en blanco'"/>
				</xsl:call-template>
			</xsl:when>
			<xsl:otherwise>
				<xsl:call-template name="regexpValidateElementIfExist">
					<xsl:with-param name="errorCodeValidate" select="'2022'"/>
					<xsl:with-param name="node" select="cac:Party/cac:PartyLegalEntity/cbc:RegistrationName"/>
					<xsl:with-param name="regexp" select="'^(?=.{1,}$)\S[^\r\n\t\f]*\S$'"/>
					<xsl:with-param name="descripcion" select="'Nombre del pasajero - Caracteres invalidos'"/>
				</xsl:call-template>
			</xsl:otherwise>
		</xsl:choose>


		<!-- [[[ Datos del Adquiriente ]]] -->

		<xsl:variable name="tipoDocAdq" select="cac:Party/cac:PartyLegalEntity/cac:ShareholderParty/cac:Party/cac:PartyIdentification/cbc:ID/@schemeID"/>
		<xsl:variable name="numDocAdq" select="cac:Party/cac:PartyLegalEntity/cac:ShareholderParty/cac:Party/cac:PartyIdentification/cbc:ID"/>

		<xsl:if test="$tipoDocAdq and $tipoDocAdq != '' and $tipoDocAdq != ' ' and $tipoDocAdq !='-'">
			<xsl:if test="not($numDocAdq) or $numDocAdq='' or $numDocAdq=' ' or $numDocAdq='-'">
				<xsl:call-template name="isTrueExpresion">
					<xsl:with-param name="errorCodeValidate" select="'3571'"/>
					<xsl:with-param name="node" select="cac:Party/cac:PartyLegalEntity/cac:ShareholderParty/cac:Party/cac:PartyIdentification/cbc:ID"/>
					<xsl:with-param name="expresion" select="true()"/>
				</xsl:call-template>
			</xsl:if>

			<xsl:call-template name="findElementInCatalog">
				<xsl:with-param name="errorCodeValidate" select="'3585'"/>
				<xsl:with-param name="catalogo" select="'06'"/>
				<xsl:with-param name="idCatalogo" select="cac:Party/cac:PartyLegalEntity/cac:ShareholderParty/cac:Party/cac:PartyIdentification/cbc:ID/@schemeID"/>
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="$numDocAdq and $numDocAdq != '' and $numDocAdq != ' ' and $numDocAdq !='-'">
			<xsl:if test="not($tipoDocAdq) or $tipoDocAdq='' or $tipoDocAdq=' ' or $tipoDocAdq='-'">
				<xsl:call-template name="isTrueExpresion">
					<xsl:with-param name="errorCodeValidate" select="'3571'"/>
					<xsl:with-param name="node" select="cac:Party/cac:PartyLegalEntity/cac:ShareholderParty/cac:Party/cac:PartyIdentification/cbc:ID/@schemeID"/>
					<xsl:with-param name="expresion" select="true()"/>
				</xsl:call-template>
			</xsl:if>

			<xsl:choose>
				<xsl:when test="string-length($numDocAdq) &gt; 15 or string-length($numDocAdq) &lt; 1 ">
					<xsl:call-template name="isTrueExpresionIfExist">
						<xsl:with-param name="errorCodeValidate" select="'3584'" />
						<xsl:with-param name="node" select="cac:Party/cac:PartyLegalEntity/cac:ShareholderParty/cac:Party/cac:PartyIdentification/cbc:ID" />
						<xsl:with-param name="expresion" select="true()" />
						<xsl:with-param name="descripcion" select="'Numero de documento del adquiriente - Longitud invalida'"/>
					</xsl:call-template>
				</xsl:when>
				<xsl:otherwise>
					<xsl:call-template name="regexpValidateElementIfExist">
						<xsl:with-param name="errorCodeValidate" select="'3584'"/>
						<xsl:with-param name="node" select="cac:Party/cac:PartyLegalEntity/cac:ShareholderParty/cac:Party/cac:PartyIdentification/cbc:ID"/>
						<xsl:with-param name="regexp" select="'^(?!\s*$)[^\s]{0,}$'"/>
						<xsl:with-param name="descripcion" select="'Numero de documento del adquiriente - Formato invalido'"/>
					</xsl:call-template>
				</xsl:otherwise>
			</xsl:choose>

			<!-- Si "Tipo de documento de identidad del adquiriente" es "1", el formato del Tag UBL es diferente a numerico de 8 digitos -->
			<xsl:if test="$tipoDocAdq ='1'">
				<xsl:call-template name="regexpValidateElementIfExist">
					<xsl:with-param name="errorCodeValidate" select="'3584'"/>
					<xsl:with-param name="node" select="cac:Party/cac:PartyLegalEntity/cac:ShareholderParty/cac:Party/cac:PartyIdentification/cbc:ID"/>
					<xsl:with-param name="regexp" select="'^[\d]{8}$'"/>
					<xsl:with-param name="descripcion" select="'Numero de documento del adquiriente - Formato invalido'"/>
				</xsl:call-template>
			</xsl:if>

			<xsl:if test="$tipoDocAdq ='6'">
				<xsl:call-template name="regexpValidateElementIfExist">
					<xsl:with-param name="errorCodeValidate" select="'3584'"/>
					<xsl:with-param name="node" select="cac:Party/cac:PartyLegalEntity/cac:ShareholderParty/cac:Party/cac:PartyIdentification/cbc:ID"/>
					<xsl:with-param name="regexp" select="'^[\d]{11}$'"/>
					<xsl:with-param name="descripcion" select="'Numero de documento del adquiriente - Formato invalido'"/>
				</xsl:call-template>
			</xsl:if>
		</xsl:if>

		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4255'"/>
			<xsl:with-param name="node" select="cac:Party/cac:PartyLegalEntity/cac:ShareholderParty/cac:Party/cac:PartyIdentification/cbc:ID/@schemeName"/>
			<xsl:with-param name="regexp" select="'^(Documento de Identidad)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
		</xsl:call-template>

		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4256'"/>
			<xsl:with-param name="node" select="cac:Party/cac:PartyLegalEntity/cac:ShareholderParty/cac:Party/cac:PartyIdentification/cbc:ID/@schemeAgencyName"/>
			<xsl:with-param name="regexp" select="'^(PE:SUNAT)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
		</xsl:call-template>

		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4257'"/>
			<xsl:with-param name="node" select="cac:Party/cac:PartyLegalEntity/cac:ShareholderParty/cac:Party/cac:PartyIdentification/cbc:ID/@schemeURI"/>
			<xsl:with-param name="regexp" select="'^(urn:pe:gob:sunat:cpe:see:gem:catalogos:catalogo06)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
		</xsl:call-template>

	</xsl:template>
	<!-- ===========================================================================================================================================
	=========================================== Fin Template cac:AccountingCustomerParty ===========================================
	===========================================================================================================================================
	-->

	<!-- ===========================================================================================================================================
	=========================================== Template cac:InvoiceLine ===========================================
	===========================================================================================================================================
	-->
	<!-- [[[ Datos del Detalle o Item ]]] -->
	<xsl:template match="cac:InvoiceLine">
		<xsl:param name="root"/>
		<xsl:param name="tasa_igv"/>

		<xsl:variable name="nroLinea" select="cbc:ID"/>

		<!-- Numero de item -->
		<xsl:call-template name="existAndRegexpValidateElement">
			<xsl:with-param name="errorCodeNotExist" select="'2023'"/>
			<xsl:with-param name="errorCodeValidate" select="'2023'"/>
			<xsl:with-param name="node" select="cbc:ID"/>
			<xsl:with-param name="regexp" select="'^(?!0*$)\d{1,3}$'"/>
			<xsl:with-param name="descripcion" select="concat('Error en la linea:', position(), '. ')"/>
		</xsl:call-template>

		<!--  El valor del Tag UBL no debe repetirse en el /Invoice ERROR 2752 -->
		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'2752'"/>
			<xsl:with-param name="node" select="cbc:ID"/>
			<xsl:with-param name="expresion" select="count(key('by-invoiceLine-id', number(cbc:ID))) > 1"/>
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', position(), '. ')"/>
		</xsl:call-template>


		<xsl:if test="cac:Item/cac:AdditionalItemProperty/cbc:NameCode[text() = '1111' or text() = '1112' or text() = '1113' or text() = '1114' or text() = '1115' or text() = '1116']">
			<xsl:call-template name="isTrueExpresion">
				<xsl:with-param name="errorCodeValidate" select="'3575'" />
				<xsl:with-param name="node" select="cac:Item/cac:AdditionalItemProperty/cbc:NameCode" />
				<xsl:with-param name="expresion" select="count(cac:Item/cac:AdditionalItemProperty/cbc:NameCode[text() = '1111']) &lt; 1" />
				<xsl:with-param name="descripcion" select="concat('Error en la linea: ', position(), '. ','Debe consignar Tipo de Boleto')"/>
			</xsl:call-template>

			<xsl:call-template name="isTrueExpresion">
				<xsl:with-param name="errorCodeValidate" select="'3575'" />
				<xsl:with-param name="node" select="cac:Item/cac:AdditionalItemProperty/cbc:NameCode" />
				<xsl:with-param name="expresion" select="count(cac:Item/cac:AdditionalItemProperty/cbc:NameCode[text() = '1112']) &lt; 1" />
				<xsl:with-param name="descripcion" select="concat('Error en la linea: ', position(), '. ','Debe consignar Numero de Boleto')"/>
			</xsl:call-template>

			<xsl:call-template name="isTrueExpresion">
				<xsl:with-param name="errorCodeValidate" select="'3575'" />
				<xsl:with-param name="node" select="cac:Item/cac:AdditionalItemProperty/cbc:NameCode" />
				<xsl:with-param name="expresion" select="count(cac:Item/cac:AdditionalItemProperty/cbc:NameCode[text() = '1113']) &lt; 1" />
				<xsl:with-param name="descripcion" select="concat('Error en la linea: ', position(), '. ','Debe consignar Itinerario')"/>
			</xsl:call-template>
		</xsl:if>

		<xsl:for-each select="cac:Item/cac:AdditionalItemProperty">

			<xsl:if test="cbc:NameCode[text() = '1111' or text() = '1112' or text() = '1113' or text() = '1114' or text() = '1115' or text() = '1116']">

				<xsl:if test="cbc:NameCode[text() = '1111' or text() = '1112' or text() = '1113' or text() = '1114']">
					<xsl:call-template name="existElement">
						<xsl:with-param name="errorCodeNotExist" select="'3586'"/>
						<xsl:with-param name="node" select="cbc:Value"/>
						<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea,' Codigo: ',cbc:NameCode)"/>
					</xsl:call-template>
				</xsl:if>

				<xsl:if test="cbc:NameCode[text() = '1115']">
					<xsl:call-template name="existElement">
						<xsl:with-param name="errorCodeNotExist" select="'3586'"/>
						<xsl:with-param name="node" select="cac:UsabilityPeriod/cbc:StartDate"/>
						<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea,' Codigo: ',cbc:NameCode)"/>
					</xsl:call-template>
				</xsl:if>

				<xsl:if test="cbc:NameCode[text() = '1116']">
					<xsl:call-template name="existElement">
						<xsl:with-param name="errorCodeNotExist" select="'3586'"/>
						<xsl:with-param name="node" select="cac:UsabilityPeriod/cbc:EndDate"/>
						<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea,' Codigo: ',cbc:NameCode)"/>
					</xsl:call-template>
				</xsl:if>

				<xsl:if test="cbc:NameCode[text()='1111']">
					<xsl:call-template name="regexpValidateElementIfExist">
						<xsl:with-param name="errorCodeValidate" select="'3576'"/>
						<xsl:with-param name="node" select="cbc:Value"/>
						<xsl:with-param name="regexp" select="'^[1-5]$'"/>
					</xsl:call-template>
				</xsl:if>

				<xsl:if test="cbc:NameCode[text()='1112']">
					<xsl:call-template name="regexpValidateElementIfExist">
						<xsl:with-param name="errorCodeValidate" select="'3576'"/>
						<xsl:with-param name="node" select="cbc:Value"/>
						<xsl:with-param name="regexp" select="'^[a-zA-Z0-9]{3,13}$'"/>
						<xsl:with-param name="descripcion" select="'Numero de boleto - Formato invalido'"/>
					</xsl:call-template>
				</xsl:if>
				<!-- Itinerario -->
				<xsl:if test="cbc:NameCode[text()='1113']">
					<xsl:choose>
						<xsl:when test="string-length(cbc:Value) &gt; 250 or string-length(cbc:Value) &lt; 3 ">
							<xsl:call-template name="regexpValidateElementIfExist">
								<xsl:with-param name="errorCodeValidate" select="'3576'"/>
								<xsl:with-param name="node" select="cbc:Value" />
								<xsl:with-param name="regexp" select="true()" />
								<xsl:with-param name="descripcion" select="'Itinerario - Longitud invalida'"/>
							</xsl:call-template>
						</xsl:when>

						<xsl:otherwise>
							<xsl:call-template name="regexpValidateElementIfExist">
								<xsl:with-param name="errorCodeValidate" select="'3576'"/>
								<xsl:with-param name="node" select="cbc:Value"/>
								<xsl:with-param name="regexp" select="'^(?!\s)(?!.*\s$)(?:[^\r\n\t-]*[^ \r\n\t-][^\r\n\t-]*)(?:-(?:[^\r\n\t-]*[^ \r\n\t-][^\r\n\t-]*))+$'"/>
								<xsl:with-param name="descripcion" select="'Itinerario - Caracteres invalidos'"/>
							</xsl:call-template>
						</xsl:otherwise>
					</xsl:choose>
				</xsl:if>

				<xsl:if test="cbc:NameCode[text()='1114']">
					<xsl:call-template name="regexpValidateElementIfExist">
						<xsl:with-param name="errorCodeValidate" select="'3576'"/>
						<xsl:with-param name="node" select="cbc:Value"/>
						<xsl:with-param name="regexp" select="'^[a-zA-Z0-9]{3,10}$'"/>
						<xsl:with-param name="descripcion" select="'Numero de vuelo - Formato invalido'"/>
					</xsl:call-template>
				</xsl:if>

				<xsl:if test="cbc:NameCode[text()='1115']">
					<xsl:call-template name="regexpValidateElementIfExist">
						<xsl:with-param name="errorCodeValidate" select="'3576'"/>
						<xsl:with-param name="node" select="cac:UsabilityPeriod/cbc:StartDate"/>
						<xsl:with-param name="regexp" select="'^(20[0-9]{2}|19[0-9]{2})-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$'"/>
					</xsl:call-template>
				</xsl:if>

				<!-- Fecha de la llegada o retorno -->
				<xsl:if test="cbc:NameCode[text()='1116']">
					<xsl:call-template name="regexpValidateElementIfExist">
						<xsl:with-param name="errorCodeValidate" select="'3576'"/>
						<xsl:with-param name="node" select="cac:UsabilityPeriod/cbc:EndDate"/>
						<xsl:with-param name="regexp" select="'^(20[0-9]{2}|19[0-9]{2})-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$'"/>
					</xsl:call-template>
				</xsl:if>
			</xsl:if>
		</xsl:for-each>

		<!-- Valor del Servicio -->
		<xsl:call-template name="validateValueTwoDecimalIfExist">
			<xsl:with-param name="errorCodeValidate" select="'2370'"/>
			<xsl:with-param name="node" select="cbc:LineExtensionAmount"/>
			<xsl:with-param name="isGreaterCero" select="false()"/>
		</xsl:call-template>

		<!-- El xml no contiene el tag de impuesto por linea (TaxtTotal) -->
		<xsl:call-template name="existElement">
			<xsl:with-param name="errorCodeNotExist" select="'3195'"/>
			<xsl:with-param name="node" select="cac:TaxTotal"/>
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea)"/>
		</xsl:call-template>

		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'3026'" />
			<xsl:with-param name="node" select="cac:TaxTotal/cbc:TaxAmount" />
			<xsl:with-param name="expresion" select="count(cac:TaxTotal) &gt; 1" />
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea)"/>
		</xsl:call-template>

		<!-- Tributos por linea de detalle -->
		<xsl:apply-templates select="cac:TaxTotal" mode="linea">
			<xsl:with-param name="nroLinea" select="$nroLinea"/>
			<xsl:with-param name="root" select="$root"/>
			<xsl:with-param name="valorServicio" select="cbc:LineExtensionAmount"/>
			<xsl:with-param name="tasa_igv" select="$tasa_igv"/>
		</xsl:apply-templates>

		<!-- Cargos y tributos por linea de detalle -->
		<xsl:apply-templates select="cac:AllowanceCharge" mode="linea">
			<xsl:with-param name="nroLinea" select="$nroLinea"/>
		</xsl:apply-templates>

	</xsl:template>

	<!-- ===========================================================================================================================================
	=========================================== Fin Template cac:InvoiceLine ===========================================
	===========================================================================================================================================
	-->

	<!-- 
    ===========================================================================================================================================
    =========================================== Template cac:InvoiceLine/cac:TaxTotal =========================================== 
    ===========================================================================================================================================
    -->
	<xsl:template match="cac:TaxTotal" mode="linea">
		<xsl:param name="nroLinea"/>
		<xsl:param name="root"/>
		<xsl:param name="valorServicio"/>
		<xsl:param name="tasa_igv"/>

		<!-- Monto total de tributos del Item -->
		<xsl:call-template name="existAndValidateValueTwoDecimal">
			<xsl:with-param name="errorCodeNotExist" select="'3021'"/>
			<xsl:with-param name="errorCodeValidate" select="'3021'"/>
			<xsl:with-param name="node" select="cbc:TaxAmount"/>
			<xsl:with-param name="isGreaterCero" select="false()"/>
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea)"/>
		</xsl:call-template>

		<xsl:apply-templates select="cac:TaxSubtotal" mode="linea">
			<xsl:with-param name="nroLinea" select="$nroLinea"/>
			<xsl:with-param name="root" select="$root"/>
			<xsl:with-param name="valorServicio" select="$valorServicio"/>
			<xsl:with-param name="tasa_igv" select="$tasa_igv"/>
		</xsl:apply-templates>
		
		<xsl:if test="count(cac:TaxSubtotal[cbc:TaxableAmount &gt; 0]) &gt; 1">
			<xsl:call-template name="isTrueExpresion">
				<xsl:with-param name="errorCodeValidate" select="'3223'" />
				<xsl:with-param name="node" select="cac:TaxSubtotal[cbc:TaxableAmount &gt; 0]/cac:TaxCategory/cac:TaxScheme/cbc:ID" />
				<xsl:with-param name="expresion" select="not(
				(cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID = '1000' and cbc:TaxableAmount &gt; 0] and cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID = '9999' and cbc:TaxableAmount &gt; 0] and count(cac:TaxSubtotal[cbc:TaxableAmount &gt; 0]) = 2) or
				(cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID = '9996' and cbc:TaxableAmount &gt; 0] and cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID = '9999' and cbc:TaxableAmount &gt; 0] and count(cac:TaxSubtotal[cbc:TaxableAmount &gt; 0]) = 2) or
				(cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID = '9997' and cbc:TaxableAmount &gt; 0] and cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID = '9999' and cbc:TaxableAmount &gt; 0] and count(cac:TaxSubtotal[cbc:TaxableAmount &gt; 0]) = 2) or
			    (cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID = '9998' and cbc:TaxableAmount &gt; 0] and cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID = '9999' and cbc:TaxableAmount &gt; 0] and count(cac:TaxSubtotal[cbc:TaxableAmount &gt; 0]) = 2))" />
				<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea)"/>
			</xsl:call-template>
		</xsl:if>

		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'3105'" />
			<xsl:with-param name="node" select="cac:TaxCategory/cac:TaxScheme/cbc:ID" />
			<xsl:with-param name="expresion" select="count(cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '1000' or text() = '9996' or text() = '9997' or text() = '9998'] and cbc:TaxableAmount &gt; 0]) &lt; 1" />
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea)"/>
		</xsl:call-template>

		<!-- Validaciones cac:TaxSubtotal -->
		<xsl:variable name="totalImpuestosxLinea" select="cbc:TaxAmount"/>
		<xsl:variable name="SumatoriaImpuestosxLinea" select="sum(cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '1000' or text() = '9999']]/cbc:TaxAmount)"/>
		<xsl:if test="cac:TaxSubtotal/cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '1000' or text() = '9999']">
			<xsl:call-template name="isTrueExpresion">
				<xsl:with-param name="errorCodeValidate" select="'4293'" />
				<xsl:with-param name="node" select="cbc:TaxAmount" />
				<xsl:with-param name="expresion" select="(round(($totalImpuestosxLinea + 1 )*100) div 100) &lt; $SumatoriaImpuestosxLinea or (round(($totalImpuestosxLinea - 1 )*100) div 100) &gt; $SumatoriaImpuestosxLinea" />
				<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea)"/>
				<xsl:with-param name="isError" select ="false()"/>
			</xsl:call-template>
		</xsl:if>

	</xsl:template>
	<!-- 
    ===========================================================================================================================================
    =========================================== Fin Template cac:InvoiceLine/cac:TaxTotal =========================================== 
    ===========================================================================================================================================
    -->

	<!-- 
    ===========================================================================================================================================
    =========================================== Template cac:InvoiceLine/cac:TaxTotal/cac:TaxSubtotal =========================================== 
    ===========================================================================================================================================
    -->
	<xsl:template match="cac:TaxSubtotal" mode="linea">
		<xsl:param name="nroLinea"/>
		<xsl:param name="root"/>
		<xsl:param name="valorServicio"/>
		<xsl:param name="tasa_igv"/>

		<!-- Variables -->
		<xsl:variable name="codigoTributo" select="cac:TaxCategory/cac:TaxScheme/cbc:ID"/>
		<xsl:variable name="codTributo">
			<xsl:choose>
				<xsl:when test="$codigoTributo = '1000'">
					<xsl:value-of select="'igv'"/>
				</xsl:when>
				<xsl:when test="$codigoTributo = '9996'">
					<xsl:value-of select="'gra'"/>
				</xsl:when>
				<xsl:when test="$codigoTributo = '9997'">
					<xsl:value-of select="'exo'"/>
				</xsl:when>
				<xsl:when test="$codigoTributo = '9998'">
					<xsl:value-of select="'ina'"/>
				</xsl:when>
				<xsl:otherwise>
					<xsl:value-of select="''"/>
				</xsl:otherwise>
			</xsl:choose>
		</xsl:variable>

		<xsl:variable name="MontoTributo" select="sum(cbc:TaxAmount)"/>
		<xsl:variable name="BaseImponible" select="sum(cbc:TaxableAmount)"/>
		<xsl:variable name="Tasa" select="sum(cac:TaxCategory/cbc:Percent)"/>
		<xsl:variable name="MontoTributoCalculado" select="$BaseImponible * $Tasa * 0.01"/>

		<!-- Fin variables -->

		<xsl:call-template name="existElement">
			<xsl:with-param name="errorCodeNotExist" select="'2037'"/>
			<xsl:with-param name="node" select="cac:TaxCategory/cac:TaxScheme/cbc:ID"/>
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Tributo: ', $codigoTributo)"/>
		</xsl:call-template>
		
		<xsl:call-template name="validateValueTwoDecimalIfExist">
			<xsl:with-param name="errorCodeNotExist" select="'3031'"/>
			<xsl:with-param name="errorCodeValidate" select="'3031'"/>
			<xsl:with-param name="node" select="cbc:TaxableAmount"/>
			<xsl:with-param name="isGreaterCero" select="false()"/>
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Tributo: ', $codigoTributo)"/>
		</xsl:call-template>

		<xsl:if test="($codigoTributo = '1000' or $codigoTributo = '9996' or $codigoTributo = '9997' or $codigoTributo = '9998') and cbc:TaxableAmount &gt; 0">
			<xsl:call-template name="isTrueExpresion">
				<xsl:with-param name="errorCodeValidate" select="'3272'"/>
				<xsl:with-param name="node" select="cbc:TaxableAmount"/>
				<xsl:with-param name="expresion" select="cbc:TaxableAmount != $valorServicio" />
				<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Tributo: ', $codigoTributo)"/>
			</xsl:call-template>
		</xsl:if>

		<xsl:call-template name="validateValueTwoDecimalIfExist">
			<xsl:with-param name="errorCodeValidate" select="'2033'"/>
			<xsl:with-param name="node" select="cbc:TaxAmount"/>
			<xsl:with-param name="isGreaterCero" select="false()"/>
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Tributo: ', $codigoTributo)"/>
		</xsl:call-template>

		<xsl:if test="$codigoTributo = '9997' or $codigoTributo = '9998'">
			<xsl:call-template name="isTrueExpresion">
				<xsl:with-param name="errorCodeValidate" select="'3110'" />
				<xsl:with-param name="node" select="cbc:TaxAmount" />
				<xsl:with-param name="expresion" select="cbc:TaxAmount != 0" />
				<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Tributo: ', $codigoTributo)"/>
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="$codigoTributo = '9996'">
			<xsl:call-template name="isTrueExpresion">
				<xsl:with-param name="errorCodeValidate" select="'3111'" />
				<xsl:with-param name="node" select="cbc:TaxAmount" />
				<xsl:with-param name="expresion" select="cbc:TaxableAmount &gt; 0.06 and cac:TaxCategory/cbc:TaxExemptionReasonCode[text() = '11' or text() = '12' or text() = '13' or text() = '14' or text() = '15' or text() = '16'] and cbc:TaxAmount = 0" />
				<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Tributo: ', $codigoTributo)"/>
			</xsl:call-template>

			<xsl:call-template name="isTrueExpresion">
				<xsl:with-param name="errorCodeValidate" select="'3110'" />
				<xsl:with-param name="node" select="cbc:TaxAmount" />
				<xsl:with-param name="expresion" select="cbc:TaxableAmount &gt; 0 and cac:TaxCategory/cbc:TaxExemptionReasonCode[text() = '21' or text() = '31' or text() = '32' or text() = '33' or text() = '34' or text() = '35' or text() = '36' or text() = '37'] and cbc:TaxAmount != 0" />
				<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Tributo: ', $codigoTributo)"/>
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="$codigoTributo = '1000'">
			<xsl:call-template name="isTrueExpresion">
				<xsl:with-param name="errorCodeValidate" select="'3111'" />
				<xsl:with-param name="node" select="cbc:TaxAmount" />
				<xsl:with-param name="expresion" select="cbc:TaxableAmount &gt; 0.06 and cbc:TaxAmount = 0" />
				<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Tributo: ', $codigoTributo)"/>
			</xsl:call-template>
        </xsl:if>

		<xsl:if test="$codigoTributo = '1000' or $codigoTributo = '9996'">
		    <xsl:if test="cac:TaxCategory/cbc:TaxExemptionReasonCode[text() = '10' or text() = '11' or text() = '12' or text() = '13' or text() = '14' or text = '15' or text() = '16']">
			    <xsl:call-template name="isTrueExpresion">
				    <xsl:with-param name="errorCodeValidate" select="'3103'" />
				    <xsl:with-param name="node" select="cbc:TaxAmount" />
				    <xsl:with-param name="expresion" select="($MontoTributo + 1 ) &lt; $MontoTributoCalculado or ($MontoTributo - 1) &gt; $MontoTributoCalculado" />
				    <xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Tributo: ', $codigoTributo, ', MontoTributoCalculado: ', $MontoTributoCalculado, ', MontoTributo: ', $MontoTributo, ', BaseImponible: ', $BaseImponible, ', Tasa: ', $Tasa)"/>
			    </xsl:call-template>
		    </xsl:if>
        </xsl:if>

		<xsl:call-template name="existElement">
			<xsl:with-param name="errorCodeNotExist" select="'2992'"/>
			<xsl:with-param name="node" select="cac:TaxCategory/cbc:Percent"/>
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Tributo: ', $codigoTributo)"/>
		</xsl:call-template>

		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'3102'"/>
			<xsl:with-param name="node" select="cac:TaxCategory/cbc:Percent"/>
			<xsl:with-param name="regexp" select="'^(?!(0)[0-9]+$)[0-9]{1,3}(\.[0-9]{1,5})?$'"/>
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Tributo: ', $codigoTributo)"/>
		</xsl:call-template>

		<xsl:if test="$codigoTributo = '9996'">
			<xsl:call-template name="isTrueExpresion">
				<xsl:with-param name="errorCodeValidate" select="'3596'" />
				<xsl:with-param name="node" select="cac:TaxCategory/cbc:Percent" />
				<xsl:with-param name="expresion" select="cbc:TaxableAmount &gt; 0 and cac:TaxCategory/cbc:TaxExemptionReasonCode[text() = '11' or text() = '12' or text() = '13' or text() = '14' or text = '15' or text() = '16'] and cac:TaxCategory/cbc:Percent != number($tasa_igv)" />
				<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Tributo: ', $codigoTributo)"/>
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="$codigoTributo = '1000'">
			<xsl:call-template name="isTrueExpresion">
				<xsl:with-param name="errorCodeValidate" select="'3596'" />
				<xsl:with-param name="node" select="cac:TaxCategory/cbc:Percent" />
				<xsl:with-param name="expresion" select="cbc:TaxableAmount &gt; 0 and cac:TaxCategory/cbc:Percent != number($tasa_igv)" />
				<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Tributo: ', $codigoTributo)"/>
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="($codigoTributo = '1000' or $codigoTributo = '9996' or $codigoTributo = '9997' or $codigoTributo = '9998') and cbc:TaxableAmount &gt; 0">
			<xsl:call-template name="existElement">
				<xsl:with-param name="errorCodeNotExist" select="'2371'"/>
				<xsl:with-param name="node" select="cac:TaxCategory/cbc:TaxExemptionReasonCode"/>
				<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Tributo: ', $codigoTributo)"/>
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="$codigoTributo = '9999'">
			<xsl:call-template name="isTrueExpresion">
				<xsl:with-param name="errorCodeValidate" select="'3050'" />
				<xsl:with-param name="node" select="cac:TaxCategory/cbc:TaxExemptionReasonCode" />
				<xsl:with-param name="expresion" select="cac:TaxCategory/cbc:TaxExemptionReasonCode" />
				<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Tributo: ', $codigoTributo)"/>
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="($codigoTributo = '1000' or $codigoTributo = '9996' or $codigoTributo = '9997' or $codigoTributo = '9998') and cbc:TaxableAmount &gt; 0">
			<!-- El valor del Tag UBL es diferente al listado segun el codigo de tributo -->
			<xsl:call-template name="findElementInCatalogProperty">
				<xsl:with-param name="errorCodeValidate" select="'2040'"/>
				<xsl:with-param name="catalogo" select="'07'"/>
				<xsl:with-param name="propiedad" select="$codTributo"/>
				<xsl:with-param name="idCatalogo" select="cac:TaxCategory/cbc:TaxExemptionReasonCode"/>
				<xsl:with-param name="valorPropiedad" select="'1'"/>
				<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Tributo: ', $codigoTributo)"/>
			</xsl:call-template>
		</xsl:if>

		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4251'"/>
			<xsl:with-param name="node" select="cac:TaxCategory/cbc:TaxExemptionReasonCode/@listAgencyName"/>
			<xsl:with-param name="regexp" select="'^(PE:SUNAT)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Tributo: ', $codigoTributo)"/>
		</xsl:call-template>

		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4252'"/>
			<xsl:with-param name="node" select="cac:TaxCategory/cbc:TaxExemptionReasonCode/@listName"/>
			<xsl:with-param name="regexp" select="'^(Afectacion del IGV)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Tributo: ', $codigoTributo)"/>
		</xsl:call-template>

		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4253'"/>
			<xsl:with-param name="node" select="cac:TaxCategory/cbc:TaxExemptionReasonCode/@listURI"/>
			<xsl:with-param name="regexp" select="'^(urn:pe:gob:sunat:cpe:see:gem:catalogos:catalogo07)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Tributo: ', $codigoTributo)"/>
		</xsl:call-template>

		<xsl:call-template name="findElementInCatalog">
			<xsl:with-param name="errorCodeValidate" select="'2036'"/>
			<xsl:with-param name="catalogo" select="'05'"/>
			<xsl:with-param name="idCatalogo" select="cac:TaxCategory/cac:TaxScheme/cbc:ID"/>
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Tributo: ', $codigoTributo)"/>
		</xsl:call-template>

		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'3067'" />
			<xsl:with-param name="node" select="cac:TaxCategory/cac:TaxScheme/cbc:ID" />
			<xsl:with-param name="expresion" select="count(key('by-tributos-in-line', concat(cac:TaxCategory/cac:TaxScheme/cbc:ID,'-', $nroLinea))) &gt; 1" />
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Tributo: ', $codigoTributo)"/>
		</xsl:call-template>

		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4255'"/>
			<xsl:with-param name="node" select="cac:TaxCategory/cac:TaxScheme/cbc:ID/@schemeName"/>
			<xsl:with-param name="regexp" select="'^(Codigo de tributos)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Tributo: ', $codigoTributo)"/>
		</xsl:call-template>

		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4256'"/>
			<xsl:with-param name="node" select="cac:TaxCategory/cac:TaxScheme/cbc:ID/@schemeAgencyName"/>
			<xsl:with-param name="regexp" select="'^(PE:SUNAT)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Tributo: ', $codigoTributo)"/>
		</xsl:call-template>

		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4257'"/>
			<xsl:with-param name="node" select="cac:TaxCategory/cac:TaxScheme/cbc:ID/@schemeURI"/>
			<xsl:with-param name="regexp" select="'^(urn:pe:gob:sunat:cpe:see:gem:catalogos:catalogo05)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Tributo: ', $codigoTributo)"/>
		</xsl:call-template>


		<xsl:if test="$codigoTributo = '9999'">
			<xsl:call-template name="isTrueExpresion">
				<xsl:with-param name="errorCodeValidate" select="'3109'" />
				<xsl:with-param name="node" select="cbc:TaxAmount" />
				<xsl:with-param name="expresion" select="($MontoTributo + 1 ) &lt; $MontoTributoCalculado or ($MontoTributo - 1) &gt; $MontoTributoCalculado" />
				<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Tributo: ', $codigoTributo)"/>
			</xsl:call-template>
		</xsl:if>

		<xsl:call-template name="existElement">
			<xsl:with-param name="errorCodeNotExist" select="'2996'"/>
			<xsl:with-param name="node" select="cac:TaxCategory/cac:TaxScheme/cbc:Name"/>
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Tributo: ', $codigoTributo)"/>
		</xsl:call-template>

		<xsl:call-template name="findElementInCatalogProperty">
			<xsl:with-param name="errorCodeValidate" select="'3051'"/>
			<xsl:with-param name="catalogo" select="'05'"/>
			<xsl:with-param name="propiedad" select="'name'"/>
			<xsl:with-param name="idCatalogo" select="cac:TaxCategory/cac:TaxScheme/cbc:ID"/>
			<xsl:with-param name="valorPropiedad" select="cac:TaxCategory/cac:TaxScheme/cbc:Name"/>
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Tributo: ', $codigoTributo)"/>
		</xsl:call-template>

		<xsl:call-template name="findElementInCatalogProperty">
			<xsl:with-param name="catalogo" select="'05'"/>
			<xsl:with-param name="propiedad" select="'UN_ECE_5153'"/>
			<xsl:with-param name="idCatalogo" select="cac:TaxCategory/cac:TaxScheme/cbc:ID"/>
			<xsl:with-param name="valorPropiedad" select="cac:TaxCategory/cac:TaxScheme/cbc:TaxTypeCode"/>
			<xsl:with-param name="errorCodeValidate" select="'2377'"/>
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Tributo: ', $codigoTributo)"/>
		</xsl:call-template>


	</xsl:template>
	<!-- 
    ===========================================================================================================================================
    =========================================== Fin Template cac:InvoiceLine/cac:TaxTotal/cac:TaxSubtotal =========================================== 
    ===========================================================================================================================================
    -->

	<!--
    ===========================================================================================================================================
    =========================================== Template cac:InvoiceLine/cac:AllowanceCharge ===========================================
    ===========================================================================================================================================
    -->
	<xsl:template match="cac:AllowanceCharge" mode="linea">
		<xsl:param name="nroLinea"/>

		<xsl:variable name="codigoCargoDescuento" select="cbc:AllowanceChargeReasonCode"/>

		<xsl:choose>
			<xsl:when test="$codigoCargoDescuento = '47' or $codigoCargoDescuento = '48'">
				<xsl:call-template name="isTrueExpresion">
					<xsl:with-param name="errorCodeValidate" select="'3114'" />
					<xsl:with-param name="node" select="cbc:ChargeIndicator" />
					<xsl:with-param name="expresion" select="cbc:ChargeIndicator/text() = 'false'" />
					<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Cargo/Descuento: ', $codigoCargoDescuento)"/>
				</xsl:call-template>
			</xsl:when>
			<xsl:when test="$codigoCargoDescuento = '00' or $codigoCargoDescuento = '01'">
				<xsl:call-template name="isTrueExpresion">
					<xsl:with-param name="errorCodeValidate" select="'3114'" />
					<xsl:with-param name="node" select="cbc:ChargeIndicator" />
					<xsl:with-param name="expresion" select="cbc:ChargeIndicator/text() = 'true'" />
					<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Cargo/Descuento: ', $codigoCargoDescuento)"/>
				</xsl:call-template>
			</xsl:when>
		</xsl:choose>

		<xsl:call-template name="existElement">
			<xsl:with-param name="errorCodeNotExist" select="'3073'"/>
			<xsl:with-param name="node" select="cbc:AllowanceChargeReasonCode"/>
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Cargo/Descuento: ', $codigoCargoDescuento)"/>
		</xsl:call-template>

		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'2954'"/>
			<xsl:with-param name="node" select="cbc:AllowanceChargeReasonCode"/>
			<xsl:with-param name="regexp" select="'^(00|01|47|48)$'"/>
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Cargo/Descuento: ', $codigoCargoDescuento)"/>
		</xsl:call-template>

		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4251'"/>
			<xsl:with-param name="node" select="cbc:AllowanceChargeReasonCode/@listAgencyName"/>
			<xsl:with-param name="regexp" select="'^(PE:SUNAT)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Cargo/Descuento: ', $codigoCargoDescuento)"/>
		</xsl:call-template>

		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4252'"/>
			<xsl:with-param name="node" select="cbc:AllowanceChargeReasonCode/@listName"/>
			<xsl:with-param name="regexp" select="'^(Cargo/descuento)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Cargo/Descuento: ', $codigoCargoDescuento)"/>
		</xsl:call-template>

		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4253'"/>
			<xsl:with-param name="node" select="cbc:AllowanceChargeReasonCode/@listURI"/>
			<xsl:with-param name="regexp" select="'^(urn:pe:gob:sunat:cpe:see:gem:catalogos:catalogo53)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Cargo/Descuento: ', $codigoCargoDescuento)"/>
		</xsl:call-template>

		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'3052'"/>
			<xsl:with-param name="node" select="cbc:MultiplierFactorNumeric"/>
			<xsl:with-param name="regexp" select="'^(?!(0)[0-9]+$)[0-9]{1,3}(\.[0-9]{1,5})?$'"/>
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Cargo/Descuento: ', $codigoCargoDescuento)"/>
		</xsl:call-template>

		<xsl:call-template name="validateValueTwoDecimalIfExist">
			<xsl:with-param name="errorCodeValidate" select="'2955'"/>
			<xsl:with-param name="node" select="cbc:Amount"/>
			<xsl:with-param name="isGreaterCero" select="false()"/>
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Cargo/Descuento: ', $codigoCargoDescuento)"/>
		</xsl:call-template>

		<xsl:variable name="montoBase" select="sum(cbc:BaseAmount)"/>
		<xsl:variable name="Factor" select="sum(cbc:MultiplierFactorNumeric)"/>
		<xsl:variable name="MontoCalculado" select="(($montoBase * 100) * ($Factor * 100000)) div 10000000"/>
		<xsl:variable name="Monto" select="cbc:Amount"/>
		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'4289'" />
			<xsl:with-param name="node" select="cbc:Amount" />
			<xsl:with-param name="expresion" select="$Factor &gt; 0 and (($Monto + 1 ) &lt; $MontoCalculado or ($Monto - 1) &gt; $MontoCalculado)" />
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Cargo/Descuento: ', $codigoCargoDescuento)"/>
			<xsl:with-param name="isError" select="false()"/>
		</xsl:call-template>

		<xsl:call-template name="validateValueTwoDecimalIfExist">
			<xsl:with-param name="errorCodeValidate" select="'3053'"/>
			<xsl:with-param name="node" select="cbc:BaseAmount"/>
			<xsl:with-param name="isGreaterCero" select="false()"/>
			<xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea, ' Cargo/Descuento: ', $codigoCargoDescuento)"/>
		</xsl:call-template>

	</xsl:template>
	<!--
    ===========================================================================================================================================
    =========================================== Fin Template cac:InvoiceLine/cac:AllowanceCharge ===========================================
    ===========================================================================================================================================
    -->

	<!--
    ===========================================================================================================================================
    =========================================== Template cac:TaxTotal (cabecera) ===========================================
    ===========================================================================================================================================
    -->
	<xsl:template match="cac:TaxTotal" mode="cabecera">
		<xsl:param name="root"/>
		<xsl:param name="tasa_igv"/>

		<xsl:variable name="codigoTributo" select="cac:TaxSubtotal/cac:TaxCategory/cac:TaxScheme/cbc:ID"/>

		<xsl:variable name="totalBaseIGV" select="sum(cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '1000']]/cbc:TaxableAmount)"/>
		<xsl:variable name="totalBaseIGVxLinea" select="sum($root/cac:InvoiceLine[cac:TaxTotal/cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '1000']]/cbc:TaxableAmount &gt; 0]/cbc:LineExtensionAmount)"/>
		<xsl:variable name="totalBaseIGVxLineav1" select="sum($root/cac:InvoiceLine/cac:TaxTotal/cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '1000']]/cbc:TaxableAmount)"/>

		<xsl:variable name="totalDescuentosGlobales" select="sum($root/cac:AllowanceCharge[cbc:AllowanceChargeReasonCode [text() = '02']]/cbc:Amount)"/>
		<xsl:variable name="totalCargosGobales" select="sum($root/cac:AllowanceCharge[cbc:AllowanceChargeReasonCode [text() = '49']]/cbc:Amount)"/>
		<xsl:variable name="totalBaseIGVCalculado" select="$totalBaseIGVxLinea - $totalDescuentosGlobales + $totalCargosGobales"/>

		<xsl:variable name="SumatoriaIGV" select="sum(cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '1000']]/cbc:TaxAmount)"/>
		<xsl:variable name="SumatoriaIGVCalculado" select="(($totalBaseIGVCalculado * 100) * ($tasa_igv * 10)) div 100000"/>

		<xsl:variable name="totalBaseInafectas" select="cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '9998']]/cbc:TaxableAmount"/>
		<xsl:variable name="totalBaseInafectasxLinea" select="sum($root/cac:InvoiceLine[cac:TaxTotal/cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '9998']]/cbc:TaxableAmount &gt; 0]/cbc:LineExtensionAmount)"/>
		<xsl:variable name="totalBaseInafectasxLineav1" select="sum($root/cac:InvoiceLine/cac:TaxTotal/cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '9998']]/cbc:TaxableAmount)"/>

		<xsl:variable name="totalBaseExoneradas" select="cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '9997']]/cbc:TaxableAmount"/>
		<xsl:variable name="totalBaseExoneradasxLinea" select="sum($root/cac:InvoiceLine[cac:TaxTotal/cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '9997']]/cbc:TaxableAmount &gt; 0]/cbc:LineExtensionAmount)"/>
		<xsl:variable name="totalBaseExoneradasxLineav1" select="sum($root/cac:InvoiceLine/cac:TaxTotal/cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '9997']]/cbc:TaxableAmount)"/>

		<xsl:variable name="totalBaseGratuitas" select="cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '9996']]/cbc:TaxableAmount"/>
		<xsl:variable name="totalBaseGratuitasxLinea" select="sum($root/cac:InvoiceLine[cac:TaxTotal/cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '9996']]/cbc:TaxableAmount &gt; 0]/cbc:LineExtensionAmount)"/>
		<xsl:variable name="totalBaseGratuitasxLineav1" select="sum($root/cac:InvoiceLine/cac:TaxTotal/cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '9996']]/cbc:TaxableAmount)"/>
		<xsl:variable name="totalGratuitas" select="cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '9996']]/cbc:TaxAmount"/>
		<xsl:variable name="totalGratuitasxLinea" select="sum($root/cac:InvoiceLine/cac:TaxTotal/cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '9996'] and cbc:TaxableAmount &gt; 0]/cbc:TaxAmount)"/>

		<xsl:variable name="totalBaseOtros" select="cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '9999']]/cbc:TaxableAmount"/>
		<xsl:variable name="totalBaseOtrosxLinea" select="sum($root/cac:InvoiceLine/cac:TaxTotal/cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '9999']]/cbc:TaxableAmount)"/>
		<xsl:variable name="totalOtros" select="cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '9999']]/cbc:TaxAmount"/>
		<xsl:variable name="totalOtrosxLinea" select="sum($root/cac:InvoiceLine/cac:TaxTotal/cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '9999'] and cbc:TaxableAmount &gt; 0]/cbc:TaxAmount)"/>

		<xsl:variable name="totalImpuestos" select="cbc:TaxAmount"/>
		<xsl:variable name="SumatoriaImpuestos" select="sum(cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '1000' or text() = '9999']]/cbc:TaxAmount)"/>

		<!-- Total impuestos -->
		<xsl:call-template name="validateValueTwoDecimalIfExist">
			<xsl:with-param name="errorCodeValidate" select="'3020'"/>
			<xsl:with-param name="node" select="cbc:TaxAmount"/>
			<xsl:with-param name="isGreaterCero" select="false()"/>
		</xsl:call-template>

		<!-- Validacion de los TaxSubtotal -->
		<xsl:apply-templates select="cac:TaxSubtotal" mode="cabecera"/>

		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'3294'" />
			<xsl:with-param name="node" select="cbc:TaxAmount" />
			<xsl:with-param name="expresion" select="(round(($totalImpuestos + 1 ) * 100) div 100) &lt; (round($SumatoriaImpuestos * 100) div 100) or (round(($totalImpuestos - 1) * 100) div 100) &gt; (round($SumatoriaImpuestos * 100) div 100)" />
		</xsl:call-template>

		<xsl:if test="$totalBaseIGVxLineav1 and $totalBaseIGVxLineav1 &gt;0">
			<xsl:call-template name="isTrueExpresion">
				<xsl:with-param name="errorCodeValidate" select="'2638'" />
				<xsl:with-param name="node" select="cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '1000']]/cbc:TaxableAmount" />
				<xsl:with-param name="expresion" select="not(cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '1000']]/cbc:TaxableAmount)" />
			</xsl:call-template>
		</xsl:if>

		<!-- Total valor de servicio inafecto -->
		<xsl:if test="$totalBaseInafectasxLineav1 and $totalBaseInafectasxLineav1 &gt;0">
			<xsl:call-template name="isTrueExpresion">
				<xsl:with-param name="errorCodeValidate" select="'2638'" />
				<xsl:with-param name="node" select="cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '9998']]/cbc:TaxableAmount" />
				<xsl:with-param name="expresion" select="not(cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '9998']]/cbc:TaxableAmount)" />
			</xsl:call-template>
		</xsl:if>

		<!-- Total valor de servicio exonerado -->
		<xsl:if test="$totalBaseExoneradasxLineav1 and $totalBaseExoneradasxLineav1 &gt;0">
			<xsl:call-template name="isTrueExpresion">
				<xsl:with-param name="errorCodeValidate" select="'2638'" />
				<xsl:with-param name="node" select="cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '9997']]/cbc:TaxableAmount" />
				<xsl:with-param name="expresion" select="not(cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '9997']]/cbc:TaxableAmount)" />
			</xsl:call-template>
		</xsl:if>

		<!-- Total valor de servicio gratuito -->
		<xsl:if test="$totalBaseGratuitasxLineav1 and $totalBaseGratuitasxLineav1 &gt;0">
			<xsl:call-template name="isTrueExpresion">
				<xsl:with-param name="errorCodeValidate" select="'2638'" />
				<xsl:with-param name="node" select="cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '9996']]/cbc:TaxableAmount" />
				<xsl:with-param name="expresion" select="not(cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '9996']]/cbc:TaxableAmount)" />
			</xsl:call-template>
		</xsl:if>

		<!-- Total valor de servicio afectos -->
        <xsl:if test="cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '1000']]/cbc:TaxableAmount">
			<xsl:call-template name="isTrueExpresion">
				<xsl:with-param name="errorCodeValidate" select="'3579'" />
				<xsl:with-param name="node" select="cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '1000']]/cbc:TaxableAmount" />
				<xsl:with-param name="expresion" select="(round(($totalBaseIGV + 1 ) * 100) div 100)  &lt; $totalBaseIGVCalculado or (round(($totalBaseIGV - 1) * 100) div 100)  &gt; $totalBaseIGVCalculado" />
			</xsl:call-template>
		</xsl:if>
		
		<!-- Total valor de servicio exoneradas -->
        <xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'3567'" />
			<xsl:with-param name="node" select="cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '9997']]/cbc:TaxableAmount" />
			<xsl:with-param name="expresion" select="(round(($totalBaseExoneradas + 1 ) * 100) div 100)  &lt; $totalBaseExoneradasxLinea or (round(($totalBaseExoneradas - 1) * 100) div 100)  &gt; $totalBaseExoneradasxLinea" />
		</xsl:call-template>
		
		<!-- Total valor de servicio inafectas -->
        <xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'3568'" />
			<xsl:with-param name="node" select="cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '9998']]/cbc:TaxableAmount" />
			<xsl:with-param name="expresion" select="(round(($totalBaseInafectas + 1 ) * 100) div 100)  &lt; $totalBaseInafectasxLinea or (round(($totalBaseInafectas - 1) * 100) div 100)  &gt; $totalBaseInafectasxLinea" />
		</xsl:call-template>
		
		<!-- Total valor de servicio gratuitas -->
        <xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'3570'" />
			<xsl:with-param name="node" select="cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '9996']]/cbc:TaxableAmount" />
			<xsl:with-param name="expresion" select="(round(($totalBaseGratuitas + 1 ) * 100) div 100)  &lt; $totalBaseGratuitasxLinea or (round(($totalBaseGratuitas - 1) * 100) div 100)  &gt; $totalBaseGratuitasxLinea" />
		</xsl:call-template>
		
		<!-- Total Otros tributos -->
		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'3297'" />
			<xsl:with-param name="node" select="cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '9999']]/cbc:TaxableAmount" />
			<xsl:with-param name="expresion" select="(round(($totalBaseOtros + 1 ) * 100) div 100)  &lt; $totalBaseOtrosxLinea or (round(($totalBaseOtros - 1) * 100) div 100)  &gt; $totalBaseOtrosxLinea" />
		</xsl:call-template>


		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'3302'" />
			<xsl:with-param name="node" select="cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '9996']]/cbc:TaxAmount" />
			<xsl:with-param name="expresion" select="(round(($totalGratuitas + 1 ) * 100) div 100)  &lt; $totalGratuitasxLinea or (round(($totalGratuitas - 1) * 100) div 100)  &gt; $totalGratuitasxLinea" />
		</xsl:call-template>

		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'3299'" />
			<xsl:with-param name="node" select="cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '9999']]/cbc:TaxAmount" />
			<xsl:with-param name="expresion" select="(round(($totalOtros + 1 ) * 100) div 100)  &lt; $totalOtrosxLinea or (round(($totalOtros - 1) * 100) div 100)  &gt; $totalOtrosxLinea" />
		</xsl:call-template>

		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'3291'" />
			<xsl:with-param name="node" select="cac:TaxSubtotal[cac:TaxCategory/cac:TaxScheme/cbc:ID[text() = '1000']]/cbc:TaxAmount" />
			<xsl:with-param name="expresion" select="($SumatoriaIGV + 1 ) &lt; $SumatoriaIGVCalculado or ($SumatoriaIGV - 1) &gt; $SumatoriaIGVCalculado" />
		</xsl:call-template>


	</xsl:template>
	<!--
    ===========================================================================================================================================
    =========================================== Fin Template cac:TaxTotal (cabecera) ===========================================
    ===========================================================================================================================================
    -->

	<!--
    ===========================================================================================================================================
    =========================================== Template cac:TaxTotal/cac:TaxSubtotal (cabecera) ===========================================
    ===========================================================================================================================================
    -->
	<xsl:template match="cac:TaxSubtotal" mode="cabecera">
		<xsl:param name="root"/>

		<xsl:variable name="codigoTributo" select="cac:TaxCategory/cac:TaxScheme/cbc:ID"/>

		<xsl:call-template name="existElement">
			<xsl:with-param name="errorCodeNotExist" select="'3059'"/>
			<xsl:with-param name="node" select="cac:TaxCategory/cac:TaxScheme/cbc:ID"/>
		</xsl:call-template>

		<xsl:call-template name="findElementInCatalog">
			<xsl:with-param name="catalogo" select="'05'"/>
			<xsl:with-param name="idCatalogo" select="cac:TaxCategory/cac:TaxScheme/cbc:ID"/>
			<xsl:with-param name="errorCodeValidate" select="'3007'"/>
			<xsl:with-param name="descripcion" select="concat('Error Tributo ', $codigoTributo)"/>
		</xsl:call-template>

		<xsl:call-template name="isTrueExpresion">
			<xsl:with-param name="errorCodeValidate" select="'3068'" />
			<xsl:with-param name="node" select="cac:TaxCategory/cac:TaxScheme/cbc:ID" />
			<xsl:with-param name="expresion" select="count(key('by-tributos-in-root', cac:TaxCategory/cac:TaxScheme/cbc:ID)) &gt; 1" />
			<xsl:with-param name="descripcion" select="concat('Error Tributo 3', $codigoTributo)"/>
		</xsl:call-template>

		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4255'"/>
			<xsl:with-param name="node" select="cac:TaxCategory/cac:TaxScheme/cbc:ID/@schemeName"/>
			<xsl:with-param name="regexp" select="'^(Codigo de tributos)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
			<xsl:with-param name="descripcion" select="concat('Error Tributo: ', $codigoTributo)"/>
		</xsl:call-template>

		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4256'"/>
			<xsl:with-param name="node" select="cac:TaxCategory/cac:TaxScheme/cbc:ID/@schemeAgencyName"/>
			<xsl:with-param name="regexp" select="'^(PE:SUNAT)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
			<xsl:with-param name="descripcion" select="concat('Error Tributo: ', $codigoTributo)"/>
		</xsl:call-template>

		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4257'"/>
			<xsl:with-param name="node" select="cac:TaxCategory/cac:TaxScheme/cbc:ID/@schemeURI"/>
			<xsl:with-param name="regexp" select="'^(urn:pe:gob:sunat:cpe:see:gem:catalogos:catalogo05)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
			<xsl:with-param name="descripcion" select="concat('Error Tributo: ', $codigoTributo)"/>
		</xsl:call-template>

		<xsl:call-template name="existElement">
			<xsl:with-param name="errorCodeNotExist" select="'2054'"/>
			<xsl:with-param name="node" select="cac:TaxCategory/cac:TaxScheme/cbc:Name"/>
			<xsl:with-param name="descripcion" select="concat('Error Tributo ', $codigoTributo)"/>
		</xsl:call-template>

		<xsl:call-template name="findElementInCatalogProperty">
			<xsl:with-param name="errorCodeValidate" select="'2964'"/>
			<xsl:with-param name="catalogo" select="'05'"/>
			<xsl:with-param name="propiedad" select="'name'"/>
			<xsl:with-param name="idCatalogo" select="cac:TaxCategory/cac:TaxScheme/cbc:ID"/>
			<xsl:with-param name="valorPropiedad" select="cac:TaxCategory/cac:TaxScheme/cbc:Name"/>
			<xsl:with-param name="descripcion" select="concat('Error Tributo ', $codigoTributo)"/>
		</xsl:call-template>

		<xsl:call-template name="existElement">
			<xsl:with-param name="errorCodeNotExist" select="'2052'"/>
			<xsl:with-param name="node" select="cac:TaxCategory/cac:TaxScheme/cbc:TaxTypeCode"/>
			<xsl:with-param name="descripcion" select="concat('Error Tributo ', $codigoTributo)"/>
		</xsl:call-template>

		<xsl:call-template name="findElementInCatalogProperty">
			<xsl:with-param name="errorCodeValidate" select="'2961'"/>
			<xsl:with-param name="catalogo" select="'05'"/>
			<xsl:with-param name="propiedad" select="'UN_ECE_5153'"/>
			<xsl:with-param name="idCatalogo" select="cac:TaxCategory/cac:TaxScheme/cbc:ID"/>
			<xsl:with-param name="valorPropiedad" select="cac:TaxCategory/cac:TaxScheme/cbc:TaxTypeCode"/>
			<xsl:with-param name="descripcion" select="concat('Error Tributo ', $codigoTributo)"/>
		</xsl:call-template>

		<xsl:call-template name="existAndValidateValueTwoDecimal">
			<xsl:with-param name="errorCodeNotExist" select="'3544'"/>
			<xsl:with-param name="errorCodeValidate" select="'3565'"/>
			<xsl:with-param name="node" select="cbc:TaxableAmount"/>
			<xsl:with-param name="isGreaterCero" select="false()"/>
		</xsl:call-template>

		<xsl:call-template name="existAndValidateValueTwoDecimal">
			<xsl:with-param name="errorCodeNotExist" select="'2048'"/>
			<xsl:with-param name="errorCodeValidate" select="'2048'"/>
			<xsl:with-param name="node" select="cbc:TaxAmount"/>
			<xsl:with-param name="isGreaterCero" select="false()"/>
			<xsl:with-param name="descripcion" select="concat('Error Tributo ', $codigoTributo)"/>
		</xsl:call-template>

		<xsl:if test="$codigoTributo = '9997' or $codigoTributo = '9998'">
			<xsl:call-template name="isTrueExpresion">
				<xsl:with-param name="errorCodeValidate" select="'3000'" />
				<xsl:with-param name="node" select="cbc:TaxAmount" />
				<xsl:with-param name="expresion" select="cbc:TaxAmount != 0" />
				<xsl:with-param name="descripcion" select="concat('Error Tributo ', $codigoTributo)"/>
			</xsl:call-template>
		</xsl:if>


	</xsl:template>
	<!--
    ===========================================================================================================================================
    =========================================== Fin Template cac:TaxTotal/cac:TaxSubtotal (cabecera) ===========================================
    ===========================================================================================================================================
    -->

	<!--
    ===========================================================================================================================================
    =========================================== Template cac:AllowanceCharge (cabecera) ===========================================
    ===========================================================================================================================================
    -->
	<xsl:template match="cac:AllowanceCharge" mode="cabecera">
		<xsl:param name="root"/>

		<xsl:variable name="codigoCargoDescuento" select="cbc:AllowanceChargeReasonCode"/>
		<xsl:variable name="factorCargoDescuento" select="sum(cbc:MultiplierFactorNumeric)"/>
		<xsl:variable name="chargeIndicatorText" select="cbc:ChargeIndicator/text()"/>

		<xsl:call-template name="validateValueTwoDecimalIfExist">
			<xsl:with-param name="errorCodeValidate" select="'3016'"/>
			<xsl:with-param name="node" select="cbc:BaseAmount"/>
			<xsl:with-param name="isGreaterCero" select="false()"/>
			<xsl:with-param name="descripcion" select="concat('Error AllowanceCharge ', cbc:BaseAmount)"/>
		</xsl:call-template>

		<xsl:choose>
			<xsl:when test="$codigoCargoDescuento = '49' or $codigoCargoDescuento = '50'">
				<xsl:call-template name="isTrueExpresion">
					<xsl:with-param name="errorCodeValidate" select="'3114'" />
					<xsl:with-param name="node" select="cbc:ChargeIndicator" />
					<xsl:with-param name="expresion" select="cbc:ChargeIndicator/text() = 'false'" />
					<xsl:with-param name="descripcion" select="concat('Error en Cargo/Descuento: ', $codigoCargoDescuento)"/>
				</xsl:call-template>
			</xsl:when>
			<xsl:when test="$codigoCargoDescuento = '02' or $codigoCargoDescuento = '03'">
				<xsl:call-template name="isTrueExpresion">
					<xsl:with-param name="errorCodeValidate" select="'3114'" />
					<xsl:with-param name="node" select="cbc:ChargeIndicator" />
					<xsl:with-param name="expresion" select="cbc:ChargeIndicator/text() = 'true'" />
					<xsl:with-param name="descripcion" select="concat('Error en Cargo/Descuento: ', $codigoCargoDescuento)"/>
				</xsl:call-template>
			</xsl:when>
		</xsl:choose>

		<xsl:call-template name="existElement">
			<xsl:with-param name="errorCodeNotExist" select="'3072'" />
			<xsl:with-param name="node" select="cbc:AllowanceChargeReasonCode" />
			<xsl:with-param name="descripcion" select="'ChargeIndicator presente pero falta o esta vacio AllowanceChargeReasonCode'" />
		</xsl:call-template>

		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'3071'"/>
			<xsl:with-param name="node" select="cbc:AllowanceChargeReasonCode"/>
			<xsl:with-param name="regexp" select="'^(02|03|49|50)$'"/>
			<xsl:with-param name="descripcion" select="concat('Motivo de Cargo/Descuento errado: ', $codigoCargoDescuento)"/>
		</xsl:call-template>

		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4251'"/>
			<xsl:with-param name="node" select="cbc:AllowanceChargeReasonCode/@listAgencyName"/>
			<xsl:with-param name="regexp" select="'^(PE:SUNAT)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
			<xsl:with-param name="descripcion" select="concat('Error AllowanceChargeReasonCode: ', cbc:AllowanceChargeReasonCode/@listAgencyName)"/>
		</xsl:call-template>

		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4252'"/>
			<xsl:with-param name="node" select="cbc:AllowanceChargeReasonCode/@listName"/>
			<xsl:with-param name="regexp" select="'^(Cargo/descuento)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
			<xsl:with-param name="descripcion" select="concat('Error AllowanceChargeReasonCode: ', cbc:AllowanceChargeReasonCode/@listName)"/>
		</xsl:call-template>

		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'4253'"/>
			<xsl:with-param name="node" select="cbc:AllowanceChargeReasonCode/@listURI"/>
			<xsl:with-param name="regexp" select="'^(urn:pe:gob:sunat:cpe:see:gem:catalogos:catalogo53)$'"/>
			<xsl:with-param name="isError" select ="false()"/>
			<xsl:with-param name="descripcion" select="concat('Error AllowanceChargeReasonCode: ', cbc:AllowanceChargeReasonCode/@listURI)"/>
		</xsl:call-template>

		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'3025'"/>
			<xsl:with-param name="node" select="cbc:MultiplierFactorNumeric"/>
			<xsl:with-param name="regexp" select="'^(?!(0)[0-9]+$)[0-9]{1,3}(\.[0-9]{1,5})?$'"/>
			<xsl:with-param name="descripcion" select="concat('Error Cargo/Descuento ', $codigoCargoDescuento)"/>
		</xsl:call-template>

		<xsl:call-template name="validateValueTwoDecimalIfExist">
			<xsl:with-param name="errorCodeValidate" select="'2968'"/>
			<xsl:with-param name="node" select="cbc:Amount"/>
			<xsl:with-param name="isGreaterCero" select="false()"/>
			<xsl:with-param name="descripcion" select="concat('Error Cargo/Descuento ', $codigoCargoDescuento)"/>
		</xsl:call-template>

		<xsl:if test="$codigoCargoDescuento and $factorCargoDescuento &gt; 0">
			<xsl:variable name="montoBase" select="sum(cbc:BaseAmount)"/>
			<xsl:variable name="MontoCalculado" select="(($montoBase * 100) * ($factorCargoDescuento * 100000)) div 10000000"/>
			<xsl:variable name="Monto" select="cbc:Amount"/>
			<xsl:call-template name="isTrueExpresion">
				<xsl:with-param name="errorCodeValidate" select="'3307'" />
				<xsl:with-param name="node" select="cbc:Amount" />
				<xsl:with-param name="expresion" select="(($Monto + 1 ) &lt; $MontoCalculado or ($Monto - 1) &gt; $MontoCalculado)" />
				<xsl:with-param name="descripcion" select="concat('Error Cargo/Descuento ', $codigoCargoDescuento)"/>
			</xsl:call-template>
		</xsl:if>

	</xsl:template>
	<!--
    ===========================================================================================================================================
    =========================================== Template cac:AllowanceCharge (cabecera) ===========================================
    ===========================================================================================================================================
    -->

</xsl:stylesheet>
