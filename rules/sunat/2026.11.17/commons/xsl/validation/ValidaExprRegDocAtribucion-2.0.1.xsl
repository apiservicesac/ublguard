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
                xmlns:date="http://exslt.org/dates-and-times" extension-element-prefixes="dp" exclude-result-prefixes="dp" version="1.0">
    <xsl:include href="local:///commons/error/validate_utils.xsl" dp:ignore-multiple="yes" />
    <!-- key Numero de lineas duplicados fin -->
    <xsl:key name="by-invoiceLine-id" match="*[local-name()='Invoice']/cac:InvoiceLine" use="number(cbc:ID)"/>
    <!-- Definir una clave para indexar los SellersItemIdentification por su ID -->
    <xsl:key name="by-sellers-item-id" match="cac:InvoiceLine" use="cac:Item/cac:SellersItemIdentification/cbc:ID" />
    <xsl:template match="/*">
        <!-- 
             ==============================================================================================================================================================
             VARIABLES 
             ==============================================================================================================================================================
        -->
        <xsl:variable name="nombreArchivo" select="dp:variable('var://context/cpe/nombreArchivoEnviado')"/>
        <xsl:variable name="numeroRuc" select="substring(dp:variable('var://context/cpe/nombreArchivoEnviado'), 1, 11)"/>
        <xsl:variable name="tipoComprobante" select="substring(dp:variable('var://context/cpe/nombreArchivoEnviado'), 13, 2)"/>
        <xsl:variable name="numeroSerie" select="substring(dp:variable('var://context/cpe/nombreArchivoEnviado'), 16, 4)"/>
        <xsl:variable name="numeroComprobante" select="substring-before(substring($nombreArchivo, 21), '.')"/>
        <xsl:variable name="cbcUBLVersionID" select="cbc:UBLVersionID"/>
        <xsl:variable name="cbcCustomizationID" select="cbc:CustomizationID"/>
        <xsl:variable name="monedaComprobante" select="cbc:DocumentCurrencyCode/text()"/>
        <xsl:variable name="descriptionCode" select="cac:InvoicePeriod/cbc:DescriptionCode" />
        <xsl:variable name="diaHoraActualSunat" select="current-dateTime()"/>
        <xsl:variable name="diaActualSunat" select="xs:date($diaHoraActualSunat)"/>
        <xsl:variable name="anioActual" select="date:year(date:date-time())"/>
        <xsl:variable name="mesActual"  select="date:month-in-year(date:date-time())"/>
        <xsl:variable name="periodoAnio" select="number(substring($descriptionCode, 1,4))"/>
        <xsl:variable name="periodoMes" select="number(substring($descriptionCode, 5,2))"/>
        <xsl:variable name="emisionAnio" select="number(substring(cbc:IssueDate,1, 4))"/>
        <xsl:variable name="emisionMes" select="number(substring(cbc:IssueDate, 6, 2))"/>
        <!--
             ==============================================================================================================================================================
             FIN VARIABLES 
             ==============================================================================================================================================================
        -->
        <!-- 
             ERROR 2075 - No existe el Tag UBL o es vacío
             ERROR 2074 - El valor del Tag UBL es diferente de "2.1"
        -->
        <xsl:call-template name="existAndRegexpValidateElement">
            <xsl:with-param name="errorCodeNotExist" select="'2075'"/>
            <xsl:with-param name="errorCodeValidate" select="'2074'"/>
            <xsl:with-param name="node" select="$cbcUBLVersionID"/>
            <xsl:with-param name="regexp" select="'^(2.1)$'"/>
        </xsl:call-template>
        <!-- 
             ERROR 2073 - No existe el Tag UBL o es vacío
             ERROR 2072 - El valor del Tag UBL es diferente de "2.0"
        -->
        <xsl:call-template name="existAndRegexpValidateElement">
            <xsl:with-param name="errorCodeNotExist" select="'2073'"/>
            <xsl:with-param name="errorCodeValidate" select="'2072'"/>
            <xsl:with-param name="node" select="$cbcCustomizationID"/>
            <xsl:with-param name="regexp" select="'^(2.0)$'"/>
        </xsl:call-template>
        <!-- 
             OBSERV 4256 - Si existe el atributo, el valor ingresado es diferente a 'PE:SUNAT'
        -->
        <xsl:call-template name="regexpValidateElementIfExist">
            <xsl:with-param name="errorCodeValidate" select="'4256'"/>
            <xsl:with-param name="node" select="$cbcCustomizationID/@schemeAgencyName"/>
            <xsl:with-param name="regexp" select="'^(PE:SUNAT)$'"/>
            <xsl:with-param name="isError" select="false()"/>
        </xsl:call-template>
        <!--
             ERROR 1035 - El número de serie del Tag UBL es diferente al número de serie del archivo
        -->
        <xsl:call-template name="isTrueExpresion">
            <xsl:with-param name="errorCodeValidate" select="'1035'"/>
            <xsl:with-param name="node" select="cbc:ID"/>
            <xsl:with-param name="expresion" select="$numeroSerie != substring(cbc:ID, 1, 4)"/>
        </xsl:call-template>
        <!-- 
             ERROR 1036 - El número correlativo de documento del Tag UBL es diferente al número de documento del archivo
        -->
        <xsl:call-template name="isTrueExpresion">
            <xsl:with-param name="errorCodeValidate" select="'1036'"/>
            <xsl:with-param name="node" select="cbc:ID"/>
            <xsl:with-param name="expresion" select="$numeroComprobante != substring(cbc:ID, 6)"/>
        </xsl:call-template>
        <!-- 
             ERROR 1001 - El formato del Tag UBL no tiene el formato:
             - [F][A-Z0-9]{3}-[0-9]{1,8}
             - [0-9]{1,4}-[0-9]{1,8}
             ERROR 1001 - No se admite el valor cero como número correlativo.
        -->
        <xsl:call-template name="regexpValidateElementIfExist">
            <xsl:with-param name="errorCodeValidate" select="'1001'"/>
            <xsl:with-param name="node" select="cbc:ID"/>
            <xsl:with-param name="regexp" select="'^(([F][A-Z0-9]{3}-[0-9]{1,8})|([0-9]{1,4}-[0-9]{1,8}))$'"/>
        </xsl:call-template>
        <xsl:call-template name="isTrueExpresion">
            <xsl:with-param name="errorCodeValidate" select="'1001'" />
            <xsl:with-param name="node" select="cbc:ID" />
            <xsl:with-param name="expresion" select="number(substring(cbc:ID, 6)) = 0" />
        </xsl:call-template>
        <!-- 
             ERROR	3545 No existe el Tag UBL o es vacío	
        -->
        <xsl:if test="not($descriptionCode) or normalize-space(string($descriptionCode)) = ''">
            <xsl:call-template name="isTrueExpresion">
                <xsl:with-param name="errorCodeValidate" select="'3545'" />
                <xsl:with-param name="node" select="$descriptionCode" />
                <xsl:with-param name="expresion" select="not($descriptionCode) or normalize-space(string($descriptionCode)) = ''" />
            </xsl:call-template>
        </xsl:if>

		<!-- 
             ERROR	3546 El valor del Tag UBL no cumple con el formato AAAAMM
             Se valida que pertenezca a un año valido 1900 - 2999
        -->
		<xsl:call-template name="regexpValidateElementIfExist">
			<xsl:with-param name="errorCodeValidate" select="'3546'"/>
			<xsl:with-param name="node" select="cac:InvoicePeriod/cbc:DescriptionCode"/>
			<!-- <xsl:with-param name="regexp" select="'^[\d]{6}$'"/> 
            <xsl:with-param name="regexp" select="'^\d{4}(0[1-9]|1[0-2])$'"/>  -->
			<xsl:with-param name="regexp" select="'^(19|20)\d{2}(0[1-9]|1[0-2])$'"/>
			<xsl:with-param name="isError" select ="true()"/>
		</xsl:call-template>


        <!-- 
             ERROR	3547 El valor de MM (posiciones 5 y 6) del valor del Tag UBL no se encuentra en el rango 01<=MM<=12
        -->
        <!--xsl:call-template name="isTrueExpresion">
            <xsl:with-param name="errorCodeValidate" select="'3547'" />
            <xsl:with-param name="node" select="cac:InvoicePeriod/cbc:DescriptionCode" />
            <xsl:with-param name="expresion" select="$periodoMes &lt; 1 or $periodoMes &gt; 12" />
        </xsl:call-template-->
        <!-- 
             ERROR	3548 El valor de AAAA (posiciones 1 al 4) del valor del Tag UBL es mayor al año actual
             OBSERV	4445 El mes MM y año AAAA no corresponde al mes y año de la 'Fecha de emisión'
        -->
        <xsl:choose>
            <xsl:when test="$periodoAnio &gt; $anioActual">
                <xsl:call-template name="isTrueExpresion">
                    <xsl:with-param name="errorCodeValidate" select="'3548'" />
                    <xsl:with-param name="node" select="$descriptionCode" />
                    <xsl:with-param name="expresion" select="true()" />
                </xsl:call-template>
            </xsl:when>
            <xsl:otherwise>
                <xsl:call-template name="isTrueExpresion">
                    <xsl:with-param name="errorCodeValidate" select="'4445'" />
                    <xsl:with-param name="node" select="$descriptionCode" />
                    <xsl:with-param name="expresion" select="$periodoAnio != $emisionAnio or $periodoMes != $emisionMes" />
                    <xsl:with-param name="isError" select ="false()"/>
                </xsl:call-template>
            </xsl:otherwise>
        </xsl:choose>
        <!-- Tipo de documento -->
        <!-- ERROR 1004 No existe el Tag UBL o es vacío -->
        <xsl:call-template name="existElement">
            <xsl:with-param name="errorCodeNotExist" select="'1004'"/>
            <xsl:with-param name="node" select="cbc:InvoiceTypeCode"/>
        </xsl:call-template>
        <!-- ERROR 1003 El valor del Tag UBL es diferente al tipo de documento del archivo  -->
        <xsl:call-template name="isTrueExpresion">
            <xsl:with-param name="errorCodeValidate" select="'1003'" />
            <xsl:with-param name="node" select="cbc:InvoiceTypeCode" />
            <xsl:with-param name="expresion" select="$tipoComprobante != '25' or cbc:InvoiceTypeCode != '25'" />
        </xsl:call-template>
        <!-- OBSERV	4251 Si existe el atributo, el valor ingresado es diferente a 'PE:SUNAT'-->
        <xsl:call-template name="regexpValidateElementIfExist">
            <xsl:with-param name="errorCodeValidate" select="'4251'"/>
            <xsl:with-param name="node" select="cbc:InvoiceTypeCode/@listAgencyName"/>
            <xsl:with-param name="regexp" select="'^(PE:SUNAT)$'"/>
            <xsl:with-param name="isError" select ="false()"/>
        </xsl:call-template>
        <!-- OBSERV	4252 Si existe el atributo, el valor ingresado es diferente a 'Tipo de Documento'-->
        <xsl:call-template name="regexpValidateElementIfExist">
            <xsl:with-param name="errorCodeValidate" select="'4252'"/>
            <xsl:with-param name="node" select="cbc:InvoiceTypeCode/@listName"/>
            <xsl:with-param name="regexp" select="'^(Tipo de Documento)$'"/>
            <xsl:with-param name="isError" select ="false()"/>
        </xsl:call-template>
        <!-- OBSERV	4253 Si existe el atributo, el valor ingresado es diferente a 'urn:pe:gob:sunat:cpe:see:gem:catalogos:catalogo01'-->
        <xsl:call-template name="regexpValidateElementIfExist">
            <xsl:with-param name="errorCodeValidate" select="'4253'"/>
            <xsl:with-param name="node" select="cbc:InvoiceTypeCode/@listURI"/>
            <xsl:with-param name="regexp" select="'^(urn:pe:gob:sunat:cpe:see:gem:catalogos:catalogo01)$'"/>
            <xsl:with-param name="isError" select ="false()"/>
        </xsl:call-template>
        <!-- ERROR 2070 No existe el Tag UBL o es vacío -->
        <xsl:variable name="documentCurrencyCode" select="cbc:DocumentCurrencyCode" />
        <xsl:if test="not($documentCurrencyCode) or normalize-space(string($documentCurrencyCode)) = ''">
            <xsl:call-template name="isTrueExpresion">
                <xsl:with-param name="errorCodeValidate" select="'2070'" />
                <xsl:with-param name="node" select="$documentCurrencyCode" />
                <xsl:with-param name="expresion" select="not($documentCurrencyCode) or normalize-space(string($documentCurrencyCode)) = ''" />
            </xsl:call-template>
        </xsl:if>
        <!-- ERROR 3088 El valor del Tag UBL es diferente al listado. -->
        <xsl:call-template name="findElementInCatalog">
            <xsl:with-param name="errorCodeValidate" select="'3088'"/>
            <xsl:with-param name="idCatalogo" select="cbc:DocumentCurrencyCode"/>
            <xsl:with-param name="catalogo" select="'02'"/>
        </xsl:call-template>
        <!-- ERROR 2337 El valor del Tag UBL es diferente al listado. -->
        <xsl:call-template name="isTrueExpresion">
            <xsl:with-param name="errorCodeValidate" select="'2337'"/>
            <xsl:with-param name="node" select="cbc:DocumentCurrencyCode"/>
            <xsl:with-param name="expresion" select="count(//*/@currencyID[not(. = $monedaComprobante)]) &gt; 0"/>
        </xsl:call-template>
        <!-- OBSERV 4254 Si existe el atributo, el valor ingresado es diferente a 'ISO 4217 Alpha' -->
        <xsl:call-template name="regexpValidateElementIfExist">
            <xsl:with-param name="errorCodeValidate" select="'4254'"/>
            <xsl:with-param name="node" select="cbc:DocumentCurrencyCode/@listID"/>
            <xsl:with-param name="regexp" select="'^(ISO 4217 Alpha)$'"/>
            <xsl:with-param name="isError" select ="false()"/>
        </xsl:call-template>
        <!-- OBSERV 4252 Si existe el atributo, el valor ingresado es diferente a 'Currency' -->
        <xsl:call-template name="regexpValidateElementIfExist">
            <xsl:with-param name="errorCodeValidate" select="'4252'"/>
            <xsl:with-param name="node" select="cbc:DocumentCurrencyCode/@listName"/>
            <xsl:with-param name="regexp" select="'^(Currency)$'"/>
            <xsl:with-param name="isError" select ="false()"/>
        </xsl:call-template>
        <!-- OBSERV 4251 Si existe el atributo, el valor ingresado es diferente a 'United Nations Economic Commission for Europe' -->
        <xsl:call-template name="regexpValidateElementIfExist">
            <xsl:with-param name="errorCodeValidate" select="'4251'"/>
            <xsl:with-param name="node" select="cbc:DocumentCurrencyCode/@listAgencyName"/>
            <xsl:with-param name="regexp" select="'^(United Nations Economic Commission for Europe)$'"/>
            <xsl:with-param name="isError" select ="false()"/>
        </xsl:call-template>
        <!-- Datos Emisor -->
        <xsl:apply-templates select="cac:AccountingSupplierParty">
            <xsl:with-param name="numeroRuc" select="$numeroRuc"/>
        </xsl:apply-templates>
        <!-- Datos Participe -->
        <xsl:apply-templates select="cac:AccountingCustomerParty">
            <xsl:with-param name="root" select="."/>
        </xsl:apply-templates>
        <xsl:for-each select="cac:InvoiceLine">
            <xsl:variable name="currentID" select="cac:Item/cac:SellersItemIdentification/cbc:ID" />
            <xsl:if test="count(key('by-sellers-item-id', $currentID))&gt; 1">
                <xsl:call-template name="isTrueExpresion">
                    <xsl:with-param name="errorCodeValidate" select="'3556'" />
                    <xsl:with-param name="node" select="$currentID" />
                    <xsl:with-param name="expresion" select="'true'" />
                    <xsl:with-param name="descripcion" select="concat('ID duplicado encontrado: ', $currentID, ' en la línea ', position())" />
                </xsl:call-template>
            </xsl:if>
        </xsl:for-each>
        <!--
             ===========================================================================================================================================
             Datos del Contrato de Participacion
             ===========================================================================================================================================
        -->
        <xsl:variable name="DocumentCode" select="cac:ContractDocumentReference/cbc:DocumentStatusCode" />
        <!-- 
             ERROR	3550  No existe el Tag UBL o es vacío
        -->
        <xsl:if test="not($DocumentCode) or normalize-space(string($DocumentCode)) = ''">
            <xsl:call-template name="isTrueExpresion">
                <xsl:with-param name="errorCodeValidate" select="'3550'" />
                <xsl:with-param name="node" select="$DocumentCode" />
                <xsl:with-param name="expresion" select="not($DocumentCode) or normalize-space(string($DocumentCode)) = ''" />
            </xsl:call-template>
        </xsl:if>
        <!-- 
             OBSERV	4446  El formato del Tag UBL es diferente a alfanumérico hasta 22 caracteres (solo se permite letras mayúsculas, números, '-' y '/', no se permite ningún otro 'whitespace character': espacio, salto de línea, tab, fin de línea, etc. Tampoco se permite solo espacios en blanco o solamente ceros)
        -->
        <xsl:choose>
            <!-- Caso: longitud mayor a 22 -->
            <xsl:when test="string-length($DocumentCode) &gt; 21">
                <xsl:call-template name="isTrueExpresion">
                    <xsl:with-param name="errorCodeValidate" select="'4446'" />
                    <xsl:with-param name="node" select="cac:ContractDocumentReference/cbc:DocumentStatusCode" />
                    <xsl:with-param name="expresion" select="true()" />
                    <xsl:with-param name="isError" select ="false()"/>
                </xsl:call-template>
            </xsl:when>
            <!-- Caso: solo ceros -->
            <xsl:when test="string-length($DocumentCode) > 0 and translate($DocumentCode, '0', '') = ''">
                <xsl:call-template name="isTrueExpresion">
                    <xsl:with-param name="errorCodeValidate" select="'4446'" />
                    <xsl:with-param name="node" select="cac:ContractDocumentReference/cbc:DocumentStatusCode" />
                    <xsl:with-param name="expresion" select="true()" />
                    <xsl:with-param name="isError" select="false()" />
                </xsl:call-template>
            </xsl:when>
            <!-- Caso válido: hasta 22 caracteres, alfanumérico permitido -->
            <xsl:otherwise>
                <xsl:call-template name="regexpValidateElementIfExist">
                    <xsl:with-param name="errorCodeValidate" select="'4446'"/>
                    <xsl:with-param name="node" select="$DocumentCode"/>
                    <xsl:with-param name="regexp" select="'^[A-Z0-9Ñ\-/]{1,22}$'"/>
                    <xsl:with-param name="isError" select ="false()"/>
                </xsl:call-template>
            </xsl:otherwise>
        </xsl:choose>
        <!-- 
             ERROR	3551  No existe el Tag UBL o es vacío
        -->
        <xsl:variable name="DocumentId" select="cac:ContractDocumentReference/cbc:ID" />
        <xsl:if test="not($DocumentId) or normalize-space(string($DocumentId)) = ''">
            <xsl:call-template name="isTrueExpresion">
                <xsl:with-param name="errorCodeValidate" select="'3551'" />
                <xsl:with-param name="node" select="$DocumentId" />
                <xsl:with-param name="expresion" select="not($DocumentId) or normalize-space(string($DocumentId)) = ''" />
            </xsl:call-template>
        </xsl:if>
        <!-- 
             OBSERV	4447  Si el formato del Tag UBL es diferente a alfanumérico de 1 a 30 caractéres (se considera cualquier carácter incluido espacio, no se permiten espacios al inicio y al final del contenido, no se permite ningún otro 'whitespace character': salto de línea, tab, fin de línea, etc.)
        -->
        <xsl:if test="$DocumentId">
            <xsl:call-template name="validateAlfanumericWithoutWhitespacesIfExistsXSLT1">
                <xsl:with-param name="errorCodeValidate" select="'4447'"/>
                <xsl:with-param name="minCharacters" select="1"/>
                <xsl:with-param name="maxCharacters" select="30"/>
                <xsl:with-param name="node" select="$DocumentId" />
                <xsl:with-param name="isError" select ="false()"/>
            </xsl:call-template>
        </xsl:if>
        <!-- 
             ERROR	3552  No existe el Tag UBL
        -->
        <xsl:variable name="ContractPartecipationPercent" select="cac:ContractDocumentReference/cac:IssuerParty/cac:PartyLegalEntity/cac:ShareholderParty/cbc:PartecipationPercent" />
        <xsl:if test="not($ContractPartecipationPercent)">
            <xsl:call-template name="isTrueExpresion">
                <xsl:with-param name="errorCodeValidate" select="'3552'" />
                <xsl:with-param name="node" select="$ContractPartecipationPercent" />
                <xsl:with-param name="expresion" select="not($ContractPartecipationPercent)" />
            </xsl:call-template>
        </xsl:if>
        <!-- 
             ERROR	3553  El formato del Tag UBL es diferente de decimal positivo de hasta 2 enteros y hasta 2 decimales
        -->
        <xsl:call-template name="regexpValidateElementIfExist">
            <xsl:with-param name="errorCodeValidate" select="'3553'"/>
            <xsl:with-param name="node" select="$ContractPartecipationPercent"/>
            <xsl:with-param name="regexp" select="'^[0-9]{1,2}(\.[0-9]{1,2})?$'"/>
        </xsl:call-template>
        <!--
             ===========================================================================================================================================
             FIN Datos del Contrato de Participacion
             ===========================================================================================================================================
        -->
        <xsl:apply-templates select="cac:InvoiceLine">
            <xsl:with-param name="root" select="."/>
        </xsl:apply-templates>
        <!--
             ===========================================================================================================================================
             Resumen Importes Totales 
             ===========================================================================================================================================
        -->
        <!-- 
             ERROR	2043 El formato del Tag UBL es diferente de decimal positivo de 12 enteros y hasta 2 decimales y diferente de cero 
        -->
        <xsl:call-template name="existAndValidateValueTwoDecimal">
            <xsl:with-param name="errorCodeNotExist" select="'2043'"/>
            <xsl:with-param name="errorCodeValidate" select="'2043'"/>
            <xsl:with-param name="node" select="cac:LegalMonetaryTotal/cbc:PayableAmount"/>
            <xsl:with-param name="isGreaterCero" select="false()"/>
        </xsl:call-template>
        <!-- 
             ERROR	3562 El valor del Tag UBL es diferente a la sumatoria de los 'Monto atribuidos' (cac:InvoiceLine/cbc:LineExtensionAmount) de los ítems, con una tolerancia + - 1
        -->
        <xsl:variable name="sumMontosAtribuidos" select="sum(cac:InvoiceLine/cbc:LineExtensionAmount)"/>
        <xsl:call-template name="isTrueExpresion">
            <xsl:with-param name="errorCodeValidate" select="'3562'" />
            <!--<xsl:with-param name="node" select="$payableAmount" />-->
            <xsl:with-param name="node" select="cac:LegalMonetaryTotal/cbc:PayableAmount" />
            <xsl:with-param name="expresion" select="cac:LegalMonetaryTotal/cbc:PayableAmount &gt; ($sumMontosAtribuidos + 1) or cac:LegalMonetaryTotal/cbc:PayableAmount &lt; ($sumMontosAtribuidos - 1) " />
            <xsl:with-param name="descripcion" select="concat('Error en la linea:', position(), '. ')"/>
        </xsl:call-template>
        <!--
             ===========================================================================================================================================
             Fin Resumen Importes Totales 
             ===========================================================================================================================================
        -->
        <!--
             ===========================================================================================================================================
             Datos adicionales de IGV sujeto a régimen de  Recuperación Anticipada
             ===========================================================================================================================================
        -->
        -->
        <!-- 
             ERROR	3563 El formato del Tag UBL es diferente de decimal positivo de 12 enteros y hasta 2 decimales y diferente de cero  
        -->
        <xsl:call-template name="existAndValidateValueTwoDecimal">
            <xsl:with-param name="errorCodeNotExist" select="'3563'"/>
            <xsl:with-param name="errorCodeValidate" select="'3563'"/>
            <xsl:with-param name="node" select="cac:TaxTotal/cbc:TaxAmount"/>
            <xsl:with-param name="isGreaterCero" select="false()"/>
        </xsl:call-template>
        <!-- 
             ERROR	3564 Si no existe el Tag UBL o es vacío, y existe 'IGV- Régimen de recuperación anticipada' con monto mayor a cero 
        -->
        <xsl:if test="cac:TaxTotal/cbc:TaxAmount &gt; 0">
            <xsl:call-template name="existElementV2">
                <xsl:with-param name="errorCodeNotExist" select="'3564'"/>
                <xsl:with-param name="node" select="cac:AdditionalDocumentReference/cbc:ID"/>
            </xsl:call-template>
        </xsl:if>
        <!-- 
             OBSERV	4450 Si el formato del Tag UBL es diferente a alfanumérico de hasta 50 caracteres (se considera cualquier carácter incluido espacio, no se permiten espacios al inicio y al final del contenido, no se permite ningún otro 'whitespace character': salto de línea, tab, fin de línea, etc.) 
        -->
        <xsl:if test="cac:AdditionalDocumentReference/cbc:ID">
            <xsl:call-template name="validateAlfanumericWithoutWhitespacesIfExistsXSLT1">
                <xsl:with-param name="errorCodeValidate" select="'4450'"/>
                <xsl:with-param name="minCharacters" select="1"/>
                <xsl:with-param name="maxCharacters" select="50"/>
                <xsl:with-param name="node" select="cac:AdditionalDocumentReference/cbc:ID" />
                <xsl:with-param name="isError" select ="false()"/>
            </xsl:call-template>
            <!-- 
             OBSERV	4451 Si existe el "Número de documento", el valor del Tag UBL es diferente de '99' 
        -->
            <xsl:call-template name="existAndRegexpValidateElement">
                <xsl:with-param name="errorCodeValidate" select="'4451'"/>
                <xsl:with-param name="node" select="cac:AdditionalDocumentReference/cbc:DocumentTypeCode"/>
                <xsl:with-param name="regexp" select="'^99$'"/>
                <xsl:with-param name="isError" select ="false()"/>
            </xsl:call-template>
        </xsl:if>
        <!--
             ===========================================================================================================================================
             Fin Datos adicionales de IGV sujeto a régimen de  Recuperación Anticipada
             ===========================================================================================================================================
        -->
        <!-- Retornamos el comprobante al flujo necesario para lotes -->
        <xsl:copy-of select="."/>
    </xsl:template>
    <!--
         ===========================================================================================================================================
         ============================================ Template cac:AccountingSupplierParty =========================================================
         ===========================================================================================================================================
    -->
    <!-- [[[ Datos del Emisor ]]] -->
    <xsl:template match="cac:AccountingSupplierParty">
        <xsl:param name="numeroRuc"/>
        <!-- ERROR 3089 Existe más de un Tag UBL cac:AccountingSupplierParty/cac:Party/cac:PartyIdentification -->
        <xsl:call-template name="isTrueExpresion">
            <xsl:with-param name="errorCodeValidate" select="'3089'"/>
            <xsl:with-param name="node" select="cac:Party/cac:PartyIdentification"/>
            <xsl:with-param name="expresion" select="count(cac:Party/cac:PartyIdentification) &gt; 1"/>
        </xsl:call-template>
        <!-- ERROR 1034 El valor del Tag UBL es diferente al RUC del nombre del XML-->
        <xsl:call-template name="isTrueExpresion">
            <xsl:with-param name="errorCodeValidate" select="'1034'" />
            <xsl:with-param name="node" select="cac:Party/cac:PartyIdentification/cbc:ID" />
            <xsl:with-param name="expresion" select="$numeroRuc != cac:Party/cac:PartyIdentification/cbc:ID" />
        </xsl:call-template>
        <!-- ERROR 1008 No existe el atributo o es vacío-->
        <!-- ERROR 1007 El valor del Tag UBL es diferente a '6'-->
        <xsl:call-template name="existAndRegexpValidateElement">
            <xsl:with-param name="errorCodeNotExist" select="'1008'"/>
            <xsl:with-param name="errorCodeValidate" select="'1007'"/>
            <xsl:with-param name="node" select="cac:Party/cac:PartyIdentification/cbc:ID/@schemeID"/>
            <xsl:with-param name="regexp" select="'^(6)$'"/>
        </xsl:call-template>
        <!-- OBSERV 4255 Si existe el atributo, el valor ingresado es diferente a 'Documento de Identidad'-->
        <xsl:call-template name="regexpValidateElementIfExist">
            <xsl:with-param name="errorCodeValidate" select="'4255'"/>
            <xsl:with-param name="node" select="cac:Party/cac:PartyIdentification/cbc:ID/@schemeName"/>
            <xsl:with-param name="regexp" select="'^(Documento de Identidad)$'"/>
            <xsl:with-param name="isError" select="false()"/>
        </xsl:call-template>
        <!-- OBSERV 4256 Si existe el atributo, el valor ingresado es diferente a 'PE:SUNAT'-->
        <xsl:call-template name="regexpValidateElementIfExist">
            <xsl:with-param name="errorCodeValidate" select="'4256'"/>
            <xsl:with-param name="node" select="cac:Party/cac:PartyIdentification/cbc:ID/@schemeAgencyName"/>
            <xsl:with-param name="regexp" select="'^(PE:SUNAT)$'"/>
            <xsl:with-param name="isError" select="false()"/>
        </xsl:call-template>
        <!-- OBSERV 4257 Si existe el atributo, el valor ingresado es diferente a 'urn:pe:gob:sunat:cpe:see:gem:catalogos:catalogo06'-->
        <xsl:call-template name="regexpValidateElementIfExist">
            <xsl:with-param name="errorCodeValidate" select="'4257'"/>
            <xsl:with-param name="node" select="cac:Party/cac:PartyIdentification/cbc:ID/@schemeURI"/>
            <xsl:with-param name="regexp" select="'^(urn:pe:gob:sunat:cpe:see:gem:catalogos:catalogo06)$'"/>
            <xsl:with-param name="isError" select="false()"/>
        </xsl:call-template>
        <!-- Nombre comercial -->
        <!-- 
             ERROR	4092  Si existe el tag, el formato del Tag UBL es diferente a alfanumérico de  3 hasta 250 caracteres  
             (se considera cualquier carácter incluido espacio, no se permiten espacios al inicio y al final del contenido, 
             no se permite ningún otro 'whitespace character': salto de línea, tab, fin de línea, etc.) 
        -->
        <xsl:variable name="registrationName" select="cac:Party/cac:PartyName/cbc:Name" />
        <xsl:if test="$registrationName">
            <xsl:call-template name="validateAlfanumericWithoutWhitespacesIfExistsXSLT1">
                <xsl:with-param name="errorCodeValidate" select="'4092'"/>
                <xsl:with-param name="minCharacters" select="3"/>
                <xsl:with-param name="maxCharacters" select="250"/>
                <xsl:with-param name="node" select="$registrationName" />
                <xsl:with-param name="isError" select ="false()"/>
            </xsl:call-template>
        </xsl:if>
        <!-- Apellidos y nombres, denominación o razón social -->
        <!-- ERROR	1037 No existe el Tag UBL o es vacío-->
        <xsl:variable name="subAccountingSupplierParty" select="cac:Party/cac:PartyLegalEntity/cbc:RegistrationName" />
        <xsl:if test="not($subAccountingSupplierParty) or normalize-space(string($subAccountingSupplierParty)) = ''">
            <xsl:call-template name="isTrueExpresion">
                <xsl:with-param name="errorCodeValidate" select="'1037'" />
                <xsl:with-param name="node" select="$subAccountingSupplierParty" />
                <xsl:with-param name="expresion" select="not($subAccountingSupplierParty) or normalize-space(string($subAccountingSupplierParty)) = ''" />
            </xsl:call-template>
        </xsl:if>
        <!-- OBSERV	4338 El formato del Tag UBL es diferente a alfanumérico de hasta 250 caracteres (se considera cualquier carácter incluido espacio, 
             no se permiten espacios al inicio y al final del contenido, no se permite ningún otro 'whitespace character': salto de línea, tab, fin de línea, etc.)-->
        <xsl:variable name="registrationNameEntity" select="cac:Party/cac:PartyLegalEntity/cbc:RegistrationName" />
        <xsl:if test="$registrationNameEntity">
            <xsl:call-template name="validateAlfanumericWithoutWhitespacesIfExistsXSLT1">
                <xsl:with-param name="errorCodeValidate" select="'4338'"/>
                <xsl:with-param name="minCharacters" select="1"/>
                <xsl:with-param name="maxCharacters" select="250"/>
                <xsl:with-param name="node" select="$registrationNameEntity" />
                <xsl:with-param name="isError" select ="false()"/>
            </xsl:call-template>
        </xsl:if>
        <!-- Domicilio fiscal -->
        <!-- 
             OBSERV	4094  Si existe el tag, El formato del Tag UBL es diferente a alfanumérico de 3 a 200 caracteres (se considera cualquier carácter incluido espacio, no se permiten espacios al inicio y al final del contenido, no se permite ningún otro 'whitespace character': salto de línea, tab, fin de línea, etc.)
        -->
        <xsl:variable name="registrationAddressLine" select="cac:Party/cac:PartyLegalEntity/cac:RegistrationAddress/cac:AddressLine/cbc:Line" />
        <xsl:if test="$registrationAddressLine">
            <xsl:call-template name="validateAlfanumericWithoutWhitespacesIfExistsXSLT1">
                <xsl:with-param name="errorCodeValidate" select="'4094'"/>
                <xsl:with-param name="minCharacters" select="3"/>
                <xsl:with-param name="maxCharacters" select="200"/>
                <xsl:with-param name="node" select="$registrationAddressLine" />
                <xsl:with-param name="isError" select ="false()"/>
            </xsl:call-template>
        </xsl:if>
        <!-- 
             OBSERV	4095  Si existe el tag, el formato del Tag UBL es diferente a alfanumérico de 1 a 25 caracteres (se considera cualquier carácter incluido espacio, no se permiten espacios al inicio y al final del contenido, no se permite ningún otro 'whitespace character': salto de línea, tab, fin de línea, etc.)
        -->
        <xsl:variable name="registrationAddressDiv" select="cac:Party/cac:PartyLegalEntity/cac:RegistrationAddress/cbc:CitySubdivisionName" />
        <xsl:if test="$registrationAddressDiv">
            <xsl:call-template name="validateAlfanumericWithoutWhitespacesIfExistsXSLT1">
                <xsl:with-param name="errorCodeValidate" select="'4095'"/>
                <xsl:with-param name="minCharacters" select="1"/>
                <xsl:with-param name="maxCharacters" select="25"/>
                <xsl:with-param name="node" select="$registrationAddressDiv" />
                <xsl:with-param name="isError" select ="false()"/>
            </xsl:call-template>
        </xsl:if>
        <!-- 
             OBSERV	4096  Si existe el tag, el formato del Tag UBL es diferente a alfanumérico de 1 a 30 caracteres (se considera cualquier carácter incluido espacio, no se permiten espacios al inicio y al final del contenido, no se permite ningún otro 'whitespace character': salto de línea, tab, fin de línea, etc.)
        -->
        <xsl:variable name="registrationAddressCity" select="cac:Party/cac:PartyLegalEntity/cac:RegistrationAddress/cbc:CityName" />
        <xsl:if test="$registrationAddressCity">
            <xsl:call-template name="validateAlfanumericWithoutWhitespacesIfExistsXSLT1">
                <xsl:with-param name="errorCodeValidate" select="'4096'"/>
                <xsl:with-param name="minCharacters" select="1"/>
                <xsl:with-param name="maxCharacters" select="30"/>
                <xsl:with-param name="node" select="$registrationAddressCity" />
                <xsl:with-param name="isError" select ="false()"/>
            </xsl:call-template>
        </xsl:if>
        <!-- 
             OBSERV	4093  Si el Tag UBL existe, el valor del Tag UBL no está en el listado
        -->
        <xsl:call-template name="findElementInCatalog">
            <xsl:with-param name="errorCodeValidate" select="'4093'"/>
            <xsl:with-param name="idCatalogo" select="cac:Party/cac:PartyLegalEntity/cac:RegistrationAddress/cbc:ID"/>
            <xsl:with-param name="catalogo" select="'13'"/>
            <xsl:with-param name="isError" select ="false()"/>
            <xsl:with-param name="descripcion" select ="'INFO'"/>
        </xsl:call-template>
        <!-- 
             OBSERV	4256  Si existe el atributo, el valor ingresado es diferente a 'PE:INEI'
        -->
        <xsl:call-template name="regexpValidateElementIfExist">
            <xsl:with-param name="errorCodeValidate" select="'4256'"/>
            <xsl:with-param name="node" select="cac:Party/cac:PartyLegalEntity/cac:RegistrationAddress/cbc:ID/@schemeAgencyName"/>
            <xsl:with-param name="regexp" select="'^(PE:INEI)$'"/>
            <xsl:with-param name="isError" select ="false()"/>
        </xsl:call-template>
        <!-- 
             OBSERV	4255  Si existe el atributo, el valor ingresado es diferente a 'Ubigeos'
        -->
        <xsl:call-template name="regexpValidateElementIfExist">
            <xsl:with-param name="errorCodeValidate" select="'4255'"/>
            <xsl:with-param name="node" select="cac:Party/cac:PartyLegalEntity/cac:RegistrationAddress/cbc:ID/@schemeName"/>
            <xsl:with-param name="regexp" select="'^(Ubigeos)$'"/>
            <xsl:with-param name="isError" select ="false()"/>
        </xsl:call-template>
        <!-- 
             OBSERV	4097  Si existe el Tag UBL, el formato del Tag UBL es diferente a alfanumérico de 1 a 30 caracteres (se considera cualquier carácter incluido espacio, no se permiten espacios al inicio y al final del contenido, no se permite ningún otro 'whitespace character': salto de línea, tab, fin de línea, etc.)
        -->
        <xsl:variable name="registrationAddressCountrySub" select="cac:Party/cac:PartyLegalEntity/cac:RegistrationAddress/cbc:CountrySubentity" />
        <xsl:if test="$registrationAddressCountrySub">
            <xsl:call-template name="validateAlfanumericWithoutWhitespacesIfExistsXSLT1">
                <xsl:with-param name="errorCodeValidate" select="'4097'"/>
                <xsl:with-param name="minCharacters" select="1"/>
                <xsl:with-param name="maxCharacters" select="30"/>
                <xsl:with-param name="node" select="$registrationAddressCountrySub" />
                <xsl:with-param name="isError" select ="false()"/>
            </xsl:call-template>
        </xsl:if>
        <!-- 
             OBSERV	4098  Si existe el Tag UBL, el formato del Tag UBL es diferente a alfanumérico de 1 a 30 caracteres (se considera cualquier carácter incluido espacio, no se permiten espacios al inicio y al final del contenido, no se permite ningún otro 'whitespace character': salto de línea, tab, fin de línea, etc.)
        -->
        <xsl:variable name="registrationAddressDistrict" select="cac:Party/cac:PartyLegalEntity/cac:RegistrationAddress/cbc:District" />
        <xsl:if test="$registrationAddressDistrict">
            <xsl:call-template name="validateAlfanumericWithoutWhitespacesIfExistsXSLT1">
                <xsl:with-param name="errorCodeValidate" select="'4098'"/>
                <xsl:with-param name="minCharacters" select="1"/>
                <xsl:with-param name="maxCharacters" select="30"/>
                <xsl:with-param name="node" select="$registrationAddressDistrict" />
                <xsl:with-param name="isError" select ="false()"/>
            </xsl:call-template>
        </xsl:if>
        <!-- 
             OBSERV	4041  Si el Tag UBL existe, el valor del Tag UBL es diferente a PE
        -->
        <xsl:call-template name="regexpValidateElementIfExist">
            <xsl:with-param name="errorCodeValidate" select="'4041'"/>
            <xsl:with-param name="node" select="cac:Party/cac:PartyLegalEntity/cac:RegistrationAddress/cac:Country/cbc:IdentificationCode"/>
            <xsl:with-param name="regexp" select="'^(PE)$'"/>
            <xsl:with-param name="isError" select ="false()"/>
        </xsl:call-template>
        <!-- 
             OBSERV	4254  Si existe el atributo, el valor ingresado es diferente a 'ISO 3166-1'
        -->
        <xsl:call-template name="regexpValidateElementIfExist">
            <xsl:with-param name="errorCodeValidate" select="'4254'"/>
            <xsl:with-param name="node" select="cac:Party/cac:PartyLegalEntity/cac:RegistrationAddress/cac:Country/cbc:IdentificationCode/@listID"/>
            <xsl:with-param name="regexp" select="'^(ISO 3166-1)$'"/>
            <xsl:with-param name="isError" select ="false()"/>
        </xsl:call-template>
        <!-- 
             OBSERV	4251  Si existe el atributo, el valor ingresado es diferente a 'United Nations Economic Commission for Europe'
        -->
        <xsl:call-template name="regexpValidateElementIfExist">
            <xsl:with-param name="errorCodeValidate" select="'4251'"/>
            <xsl:with-param name="node" select="cac:Party/cac:PartyLegalEntity/cac:RegistrationAddress/cac:Country/cbc:IdentificationCode/@listAgencyName"/>
            <xsl:with-param name="regexp" select="'^(United Nations Economic Commission for Europe)$'"/>
            <xsl:with-param name="isError" select ="false()"/>
        </xsl:call-template>
        <!-- 
             OBSERV	4252  Si existe el atributo, el valor ingresado es diferente a 'Country'
        -->
        <xsl:call-template name="regexpValidateElementIfExist">
            <xsl:with-param name="errorCodeValidate" select="'4252'"/>
            <xsl:with-param name="node" select="cac:Party/cac:PartyLegalEntity/cac:RegistrationAddress/cac:Country/cbc:IdentificationCode/@listName"/>
            <xsl:with-param name="regexp" select="'^(Country)$'"/>
            <xsl:with-param name="isError" select ="false()"/>
        </xsl:call-template>
    </xsl:template>
    <!--
         ===========================================================================================================================================
         =========================================== Fin Template cac:AccountingSupplierParty ======================================================
         ===========================================================================================================================================
    -->
    <!--
         ===========================================================================================================================================
         ============================================ Template cac:AccountingCustomerParty =========================================================
         ===========================================================================================================================================
    -->
    <xsl:template match="cac:AccountingCustomerParty">
        <xsl:param name="root"/>
        <!-- ERROR	3090 Existe más de un Tag UBL en el XML cac:AccountingCustomerParty/cac:Party/cac:PartyIdentification -->
        <xsl:variable name="tipoDctoCustomer" select="string(cac:Party/cac:PartyIdentification/cbc:ID/@schemeID)" />
        <xsl:call-template name="isTrueExpresion">
            <xsl:with-param name="errorCodeValidate" select="'3090'" />
            <xsl:with-param name="node" select="cac:Party/cac:PartyIdentification/cbc:ID" />
            <xsl:with-param name="expresion" select="count(cac:Party/cac:PartyIdentification/cbc:ID) &gt; 1" />
        </xsl:call-template>
        <!-- 
             ERROR	2014  No existe el Tag UBL o es vacío
        -->
        <xsl:variable name="AccountingCustomerPartyId" select="cac:Party/cac:PartyIdentification/cbc:ID" />
        <xsl:if test="not($AccountingCustomerPartyId) or normalize-space(string($AccountingCustomerPartyId)) = ''">
            <xsl:call-template name="isTrueExpresion">
                <xsl:with-param name="errorCodeValidate" select="'2014'" />
                <xsl:with-param name="node" select="$AccountingCustomerPartyId" />
                <xsl:with-param name="expresion" select="not($AccountingCustomerPartyId) or normalize-space(string($AccountingCustomerPartyId)) = ''" />
            </xsl:call-template>
        </xsl:if>
        <!-- 
             ERROR	2017  Si 'Tipo de documento del adquiriente o usuario' es '6', el formato del Tag UBL es diferente a numérico de 11 dígitos
        -->
        <xsl:if test="$tipoDctoCustomer = '6'">
            <xsl:call-template name="regexpValidateElementIfExist">
                <xsl:with-param name="errorCodeValidate" select="'2017'"/>
                <xsl:with-param name="node" select="cac:Party/cac:PartyIdentification/cbc:ID"/>
                <xsl:with-param name="regexp" select="'^[\d]{11}$'"/>
            </xsl:call-template>
        </xsl:if>
        <!-- 
             ERROR	2015 No existe el atributo o es vacío
             ERROR	2800 El valor del Tag UBL es diferente a '6'
        -->
        <xsl:call-template name="existAndRegexpValidateElement">
            <xsl:with-param name="errorCodeNotExist" select="'2015'"/>
            <xsl:with-param name="errorCodeValidate" select="'2800'"/>
            <xsl:with-param name="node" select="cac:Party/cac:PartyIdentification/cbc:ID/@schemeID"/>
            <xsl:with-param name="regexp" select="'^(6)$'"/>
        </xsl:call-template>
        <!-- 
             OBSERV	4255 Si existe el atributo, el valor ingresado es diferente a 'Documento de Identidad'
        -->
        <xsl:call-template name="regexpValidateElementIfExist">
            <xsl:with-param name="errorCodeValidate" select="'4255'"/>
            <xsl:with-param name="node" select="cac:Party/cac:PartyIdentification/cbc:ID/@schemeName"/>
            <xsl:with-param name="regexp" select="'^(Documento de Identidad)$'"/>
            <xsl:with-param name="isError" select="false()"/>
        </xsl:call-template>
        <!-- 
             OBSERV	4256 Si existe el atributo, el valor ingresado es diferente a 'PE:SUNAT'
        -->
        <xsl:call-template name="regexpValidateElementIfExist">
            <xsl:with-param name="errorCodeValidate" select="'4256'"/>
            <xsl:with-param name="node" select="cac:Party/cac:PartyIdentification/cbc:ID/@schemeAgencyName"/>
            <xsl:with-param name="regexp" select="'^(PE:SUNAT)$'"/>
            <xsl:with-param name="isError" select="false()"/>
        </xsl:call-template>
        <!-- 
             OBSERV	4257 Si existe el atributo, el valor ingresado es diferente a 'urn:pe:gob:sunat:cpe:see:gem:catalogos:catalogo06'
        -->
        <xsl:call-template name="regexpValidateElementIfExist">
            <xsl:with-param name="errorCodeValidate" select="'4257'"/>
            <xsl:with-param name="node" select="cac:Party/cac:PartyIdentification/cbc:ID/@schemeURI"/>
            <xsl:with-param name="regexp" select="'^(urn:pe:gob:sunat:cpe:see:gem:catalogos:catalogo06)$'"/>
            <xsl:with-param name="isError" select="false()"/>
        </xsl:call-template>
        <!-- 
             ERROR	2021 No existe el Tag UBL o es vacío
        -->
        <xsl:variable name="AccountingRegName" select="cac:Party/cac:PartyLegalEntity/cbc:RegistrationName" />
        <xsl:if test="not($AccountingRegName) or normalize-space(string($AccountingRegName)) = ''">
            <xsl:call-template name="isTrueExpresion">
                <xsl:with-param name="errorCodeValidate" select="'2021'" />
                <xsl:with-param name="node" select="$AccountingRegName" />
                <xsl:with-param name="expresion" select="not($AccountingRegName) or normalize-space(string($AccountingRegName)) = ''" />
            </xsl:call-template>
        </xsl:if>
        <!-- 
             ERROR	2022  El formato del Tag UBL es diferente a alfanumérico de X hasta Y caracteres (se considera cualquier carácter incluido espacio, no se permiten espacios al inicio y al final del contenido, no se permite ningún otro 'whitespace character': salto de línea, tab, fin de línea, etc.)
        -->
        <xsl:if test="$AccountingRegName">
            <xsl:call-template name="validateAlfanumericWithoutWhitespacesIfExistsXSLT1">
                <xsl:with-param name="errorCodeValidate" select="'2022'"/>
                <xsl:with-param name="minCharacters" select="3"/>
                <xsl:with-param name="maxCharacters" select="250"/>
                <xsl:with-param name="node" select="$AccountingRegName" />
                <xsl:with-param name="isError" select ="true()"/>
            </xsl:call-template>
        </xsl:if>
    </xsl:template>
    <!--
         ===========================================================================================================================================
         =========================================== Fin Template cac:AccountingCustomerParty ======================================================
         ===========================================================================================================================================
    -->
    <xsl:template match="cac:InvoiceLine">
        <xsl:param name="root"/>
        <xsl:variable name="nroLinea" select="cbc:ID"/>
        <!-- 
             1 = Valor de operaciones afectas IGV
             2 = Valor de operaciones no afectas IGV 
             3 = IGV de operaciones afectas 
             4 = Costos y Gastos no afectos IGV" -->
        <xsl:variable name="valorOpAfectas" select="$root/cac:InvoiceLine[cac:Item/cac:SellersItemIdentification/cbc:ID = '1']/cac:Price/cbc:PriceAmount" />
        <xsl:variable name="valorOpNoAfectas" select="$root/cac:InvoiceLine[cac:Item/cac:SellersItemIdentification/cbc:ID = '2']/cac:Price/cbc:PriceAmount" />
        <xsl:variable name="igvOpAfectas" select="$root/cac:InvoiceLine[cac:Item/cac:SellersItemIdentification/cbc:ID = '3']/cac:Price/cbc:PriceAmount" />
        <xsl:variable name="costosYGastosNoAfectos" select="$root/cac:InvoiceLine[cac:Item/cac:SellersItemIdentification/cbc:ID = '4']/cac:Price/cbc:PriceAmount" />
        <!-- 
             ERROR	2023    El formato del Tag UBL es diferente de numérico de 1 dígito; o, es igual cero. 
        -->
        <xsl:call-template name="existAndRegexpValidateElement">
            <xsl:with-param name="errorCodeNotExist" select="'2023'"/>
            <xsl:with-param name="errorCodeValidate" select="'2023'"/>
            <xsl:with-param name="node" select="cbc:ID"/>
            <xsl:with-param name="regexp" select="'^(?!0*$)\d{1}$'"/>
            <xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea)"/>
        </xsl:call-template>
        <!-- 
             ERROR	2752    El valor del Tag UBL no debe repetirse en el /Invoice 
        -->
        <xsl:call-template name="isTrueExpresion">
            <xsl:with-param name="errorCodeValidate" select="'2752'" />
            <xsl:with-param name="node" select="cbc:ID" />
            <xsl:with-param name="expresion" select="count(key('by-invoiceLine-id', number(cbc:ID))) &gt; 1"/>
            <xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea)"/>
        </xsl:call-template>
        <!-- 
             ERROR	3554    No existe el Tag UBL o es vacío 
        -->
        <xsl:variable name="subID" select="cac:Item/cac:SellersItemIdentification/cbc:ID" />
        <xsl:if test="not($subID) or normalize-space(string($subID)) = ''">
            <xsl:call-template name="isTrueExpresion">
                <xsl:with-param name="errorCodeValidate" select="'3554'" />
                <xsl:with-param name="node" select="$subID" />
                <xsl:with-param name="expresion" select="not($subID) or normalize-space(string($subID)) = ''" />
                <xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea)"/>
            </xsl:call-template>
        </xsl:if>
        <!-- 
             ERROR	3555    El valor del Tag UBL es diferente de '1', '2', '3' y '4'  
        -->
        <xsl:call-template name="existAndRegexpValidateElement">
            <xsl:with-param name="errorCodeValidate" select="'3555'"/>
            <xsl:with-param name="node" select="$subID"/>
            <xsl:with-param name="regexp" select="'^(1|2|3|4)$'"/>
            <xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea)"/>
        </xsl:call-template>
        <!-- 
             OBSERV	4448    Si el formato del Tag UBL es diferente a alfanumérico de 1 a 200 caractéres (se considera cualquier carácter incluido espacio, no se permiten espacios al inicio y al final del contenido, no se permite ningún otro 'whitespace character': salto de línea, tab, fin de línea, etc.) 
        -->
        <xsl:variable name="ItemDescription" select="cac:Item/cbc:Description" />
        <xsl:if test="$ItemDescription">
            <xsl:call-template name="validateAlfanumericWithoutWhitespacesIfExistsXSLT1">
                <xsl:with-param name="errorCodeValidate" select="'4448'"/>
                <xsl:with-param name="minCharacters" select="1"/>
                <xsl:with-param name="maxCharacters" select="200"/>
                <xsl:with-param name="node" select="$ItemDescription" />
                <xsl:with-param name="isError" select ="false()"/>
                <xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea)"/>
            </xsl:call-template>
        </xsl:if>
        <!-- 
             ERROR	3557    No existe el Tag UBL 
        -->
        <xsl:variable name="priceAmount" select="cac:Price/cbc:PriceAmount"/>
        <!-- El xml no contiene el tag de impuesto por linea (TaxtTotal) -->
        <xsl:call-template name="existElement">
            <xsl:with-param name="errorCodeNotExist" select="'3557'"/>
            <xsl:with-param name="node" select="$priceAmount"/>
            <xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea)"/>
        </xsl:call-template>
        <!-- 
             ERROR	2067    El formato del Tag UBL es diferente de decimal positivo de 12 enteros y hasta 2 decimales y diferente de cero  
        -->
        <xsl:call-template name="existAndRegexpValidateElement">
            <xsl:with-param name="errorCodeValidate" select="'2067'"/>
            <xsl:with-param name="node" select="$priceAmount"/>
            <xsl:with-param name="regexp" select="'^\d{1,12}(\.\d{1,2})?$'"/>
            <xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea)"/>
        </xsl:call-template>
        <!-- 
             ERROR	3558    Si 'Indicador de tipo de monto' es '1' (Valor de Operaciones afectas IGV) , y campo 'IGV de operaciones afectas' no existe o es cero, el valor del Tag UBL es diferente de cero 
        -->
        <xsl:if test="cac:Item/cac:SellersItemIdentification/cbc:ID = '1' and count($igvOpAfectas) = 0 or number($igvOpAfectas) = 0">
            <xsl:variable name="valorOpAfectasNumber" select="number($valorOpAfectas)" />
            <xsl:if test="not($valorOpAfectasNumber = 0)">
                <xsl:call-template name="isTrueExpresion">
                    <xsl:with-param name="errorCodeValidate" select="'3558'" />
                    <xsl:with-param name="node" select=".[cac:Item/cac:SellersItemIdentification/cbc:ID = '1']/cac:Price/cbc:PriceAmount" />
                    <xsl:with-param name="expresion" select="not($valorOpAfectasNumber = 0)" />
                    <xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea)"/>
                </xsl:call-template>
            </xsl:if>
        </xsl:if>
        <!-- 
             ERROR	3559    Si 'Indicador de tipo de monto' es '3' (IGV de operaciones afectas), y campo 'Valor de operaciones afectas - IGV' no existe o es cero, el valor del Tag UBL es diferente de cero 
        -->
        <xsl:if test="cac:Item/cac:SellersItemIdentification/cbc:ID = '3' and count($valorOpAfectas) = 0 or number($valorOpAfectas) = 0">
            <xsl:call-template name="isTrueExpresion">
                <xsl:with-param name="errorCodeValidate" select="'3559'" />
                <xsl:with-param name="node" select=".[cac:Item/cac:SellersItemIdentification/cbc:ID = '3']/cac:Price/cbc:PriceAmount" />
                <xsl:with-param name="expresion" select="number($igvOpAfectas) != 0" />
                <xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea)"/>
            </xsl:call-template>
        </xsl:if>
        <!-- 
             OBSERV	4449    Si 'Indicador de tipo de monto' es '3' (IGV de operaciones afectas), el valor del Tag UBL es diferente de cero y mayor que el campo 'Valor de operaciones afectas IGV' por 0.18, con una tolerancia de + 1 
        -->
        <xsl:if test="cac:Item/cac:SellersItemIdentification/cbc:ID = '3'">
            <xsl:variable name="igvCalculado" select="($valorOpAfectas * 100 * 18) div 10000"/>
            <xsl:variable name="diferencia" select="$igvOpAfectas - $igvCalculado"/>
            <xsl:call-template name="isTrueExpresion">
                <xsl:with-param name="errorCodeValidate" select="'4449'"/>
                <xsl:with-param name="node" select="cac:Item[cac:SellersItemIdentification/cbc:ID = '3']/cac:Price/cbc:PriceAmount"/>
                <!-- Validación: distinto de cero y fuera de tolerancia +1 -->
                <xsl:with-param name="expresion"  select="number($igvOpAfectas) != 0 and ( $diferencia &gt; 1)"/>
                <xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea)"/>
                <xsl:with-param name="isError" select="false()"/>
            </xsl:call-template>
        </xsl:if>
        <!-- 
             ERROR	2370    El formato del Tag UBL es diferente de decimal positivo de 12 enteros y hasta 2 decimales y diferente de cero  
        -->
        <!--
        <xsl:call-template name="existAndRegexpValidateElement">
            <xsl:with-param name="errorCodeValidate" select="'2370'"/>
            <xsl:with-param name="node" select="cbc:LineExtensionAmount"/>
            <xsl:with-param name="regexp" select="'^(?!0*(\.0{1,2})?$)\d{1,12}(\.\d{1,2})?$'"/> 
            <xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea)"/>
        </xsl:call-template>
        -->
        <xsl:call-template name="existAndValidateValueTwoDecimal">
            <xsl:with-param name="errorCodeNotExist" select="'2370'"/>
            <xsl:with-param name="errorCodeValidate" select="'2370'"/>
            <xsl:with-param name="node" select="cbc:LineExtensionAmount"/>
            <xsl:with-param name="isGreaterCero" select="false()"/>
        </xsl:call-template>
        <!-- 
             ERROR	3560    El 'Monto a atribuir' es igual a cero, el valor del Tag UBL es diferente de cero  
        -->
        <xsl:call-template name="isTrueExpresion">
            <xsl:with-param name="errorCodeValidate" select="'3560'" />
            <xsl:with-param name="node" select="cbc:LineExtensionAmount" />
            <xsl:with-param name="expresion"  select="$priceAmount = 0 and cbc:LineExtensionAmount != 0" />
            <xsl:with-param name="descripcion" select="concat('Error en la linea: ', position())"/>
        </xsl:call-template>
        <!-- 
             ERROR	3561    Si el campo 'Monto por atribuir' es mayor a cero, el valor del Tag UBL es diferente de 'Monto a atribuir' por 'Porcentaje de atribución' dividido entre 100, con una tolerancia de + - 1 
        -->
        <xsl:if test="cac:Price/cbc:PriceAmount &gt; 0">
            <xsl:variable name="atribucionCalculado" select="cac:Price/cbc:PriceAmount * ($root/cac:ContractDocumentReference/cac:IssuerParty/cac:PartyLegalEntity/cac:ShareholderParty/cbc:PartecipationPercent) div 100" />
            <xsl:call-template name="isTrueExpresion">
                <xsl:with-param name="errorCodeValidate" select="'3561'" />
                <xsl:with-param name="node" select="cbc:LineExtensionAmount" />
                <xsl:with-param name="expresion" select="(cbc:LineExtensionAmount &gt; ($atribucionCalculado + 1) or cbc:LineExtensionAmount &lt; ($atribucionCalculado - 1))" />
                <xsl:with-param name="descripcion" select="concat('Error en la linea: ', $nroLinea)"/>
            </xsl:call-template>
        </xsl:if>
    </xsl:template>
    <!--
         ===========================================================================================================================================
         
         =========================================== Fin Template Invoice/cac:InvoiceLine ===========================================
         
         ===========================================================================================================================================
    -->
</xsl:stylesheet>