//! Every fixed value the library relies on, grouped by what it names.

/// Namespaces of the languages the rule stylesheets are written in.
pub struct LanguageNamespaces;

impl LanguageNamespaces {
    /// XSLT instructions.
    pub const XSLT: &'static str = "http://www.w3.org/1999/XSL/Transform";
    /// EXSLT regular expressions, used as `regexp:match`.
    pub const EXSLT_REGULAR_EXPRESSIONS: &'static str = "http://exslt.org/regular-expressions";
    /// EXSLT dates and times, used as `date:seconds` and its siblings.
    pub const EXSLT_DATES: &'static str = "http://exslt.org/dates-and-times";
    /// IBM DataPower extensions, where the tax authority's rules first ran.
    pub const DATAPOWER: &'static str = "http://www.datapower.com/extensions";
}

/// Local names of the XSLT elements the engine runs.
pub struct XsltElements;

impl XsltElements {
    /// `xsl:template`.
    pub const TEMPLATE: &'static str = "template";
    /// `xsl:include`.
    pub const INCLUDE: &'static str = "include";
    /// `xsl:key`.
    pub const KEY_DECLARATION: &'static str = "key";
    /// `xsl:variable`.
    pub const VARIABLE: &'static str = "variable";
    /// `xsl:param`.
    pub const PARAMETER: &'static str = "param";
    /// `xsl:with-param`.
    pub const ARGUMENT: &'static str = "with-param";
    /// `xsl:call-template`.
    pub const CALL_TEMPLATE: &'static str = "call-template";
    /// `xsl:apply-templates`.
    pub const APPLY_TEMPLATES: &'static str = "apply-templates";
    /// `xsl:if`.
    pub const CONDITION: &'static str = "if";
    /// `xsl:choose`.
    pub const CHOICE: &'static str = "choose";
    /// `xsl:when`.
    pub const CHOICE_BRANCH: &'static str = "when";
    /// `xsl:otherwise`.
    pub const CHOICE_FALLBACK: &'static str = "otherwise";
    /// `xsl:value-of`.
    pub const VALUE_OF: &'static str = "value-of";
    /// `xsl:copy-of`.
    pub const COPY_OF: &'static str = "copy-of";
    /// `xsl:text`.
    pub const TEXT: &'static str = "text";
    /// `xsl:for-each`.
    pub const FOR_EACH: &'static str = "for-each";
    /// `xsl:message`.
    pub const MESSAGE: &'static str = "message";
    /// `xsl:element`.
    pub const ELEMENT: &'static str = "element";
    /// `xsl:attribute`.
    pub const ATTRIBUTE: &'static str = "attribute";
    /// Top-level elements that only tune the output, which a validation has none of.
    pub const OUTPUT_SETTINGS: [&'static str; 4] =
        ["output", "strip-space", "preserve-space", "decimal-format"];
}

/// Attributes of the XSLT elements the engine reads.
pub struct XsltAttributes;

impl XsltAttributes {
    /// Name of a template, variable, parameter or key.
    pub const NAME: &'static str = "name";
    /// Expression a value comes from.
    pub const SELECT: &'static str = "select";
    /// Condition of `xsl:if` and `xsl:when`.
    pub const TEST: &'static str = "test";
    /// Pattern of a template or a key.
    pub const MATCH: &'static str = "match";
    /// Mode of a template or of `xsl:apply-templates`.
    pub const MODE: &'static str = "mode";
    /// Explicit priority of a template.
    pub const PRIORITY: &'static str = "priority";
    /// Expression a key indexes nodes by.
    pub const KEY_VALUE: &'static str = "use";
    /// File an `xsl:include` brings in.
    pub const HREF: &'static str = "href";
    /// Whether an `xsl:message` ends the transformation.
    pub const TERMINATE: &'static str = "terminate";
    /// Value of `terminate` that ends it.
    pub const TERMINATE_YES: &'static str = "yes";
}

/// Templates through which a rule stylesheet reports what it found.
pub struct ReportingTemplates;

impl ReportingTemplates {
    /// Rejects the document with a code and a message.
    pub const REJECTION: &'static str = "rejectCall";
    /// Records an observation and lets the validation go on.
    pub const OBSERVATION: &'static str = "addWarning";
}

/// Names of the parameters of the reporting templates.
pub struct ReportingParameters;

impl ReportingParameters {
    /// Code of a rejection.
    pub const REJECTION_CODE: &'static str = "errorCode";
    /// Message of a rejection.
    pub const REJECTION_MESSAGE: &'static str = "errorMessage";
    /// Code of an observation.
    pub const OBSERVATION_CODE: &'static str = "warningCode";
    /// Message of an observation.
    pub const OBSERVATION_MESSAGE: &'static str = "warningMessage";
}

/// Values every rule stylesheet expects from whoever runs it.
pub struct StylesheetInputs;

impl StylesheetInputs {
    /// Global parameter holding the name of the file sent to the tax authority.
    pub const SENT_FILE_NAME: &'static str = "nombreArchivoEnviado";
    /// The same value, as DataPower handed it to the rules.
    pub const SENT_FILE_NAME_VARIABLE: &'static str = "var://context/cpe/nombreArchivoEnviado";
}

/// Functions the engine adds to XPath 1.0, by local name.
pub struct ExtensionFunctionNames;

impl ExtensionFunctionNames {
    /// `regexp:match`.
    pub const REGULAR_EXPRESSION_MATCH: &'static str = "match";
    /// XPath 2.0 `matches`, which the rules call without a prefix.
    pub const MATCHES: &'static str = "matches";
    /// `date:seconds`.
    pub const SECONDS: &'static str = "seconds";
    /// `date:difference`.
    pub const DIFFERENCE: &'static str = "difference";
    /// `date:date`.
    pub const TODAY: &'static str = "date";
    /// XPath 2.0 `current-date`, which the rules call without a prefix.
    pub const CURRENT_DATE: &'static str = "current-date";
    /// `dp:variable`.
    pub const DATAPOWER_VARIABLE: &'static str = "variable";
    /// XSLT `format-number`.
    pub const FORMAT_NUMBER: &'static str = "format-number";
    /// XSLT `key`.
    pub const KEY_LOOKUP: &'static str = "key";
    /// XPath `position`, replaced so it knows the node being iterated.
    pub const POSITION: &'static str = "position";
    /// XPath `last`, replaced so it knows the size of the iteration.
    pub const LAST: &'static str = "last";
}

/// Calls the engine resolves itself before handing an expression to XPath.
pub struct DeferredFunctionNames;

impl DeferredFunctionNames {
    /// XSLT `document`, which opens a catalog.
    pub const DOCUMENT: &'static str = "document";
    /// EXSLT `dyn:evaluate`, which runs an expression built as text.
    pub const DYNAMIC_EVALUATION: &'static str = "dyn:evaluate";
    /// Prefix of the variables that stand for those calls.
    pub const VARIABLE_PREFIX: &'static str = "ublguard-deferred-";
}

/// Default priorities XSLT 1.0 gives template patterns.
pub struct PatternPriorities;

impl PatternPriorities {
    /// A pattern naming one element.
    pub const NAME: f64 = 0.0;
    /// A pattern naming every element of a namespace.
    pub const NAMESPACE_WILDCARD: f64 = -0.25;
    /// A pattern matching any element.
    pub const WILDCARD: f64 = -0.5;
    /// A pattern with several steps or a predicate.
    pub const COMPOUND: f64 = 0.5;
    /// The whole-document search a relative pattern becomes.
    pub const DESCENDANT_PREFIX: &'static str = "//";
}

/// Fixed pieces of the XPath the engine writes itself.
pub struct XPathFragments;

impl XPathFragments {
    /// Nodes `xsl:apply-templates` visits when it has no `select`.
    pub const CHILD_NODES: &'static str = "node()";
    /// Element holding the text of a result tree fragment.
    pub const FRAGMENT_ELEMENT: &'static str = "fragment";
}

/// Layout of a rule pack on disk.
pub struct RulePackLayout;

impl RulePackLayout {
    /// File describing the pack and the stylesheet of each kind of document.
    pub const MANIFEST: &'static str = "pack.toml";
    /// Leading byte order mark some of the tax authority's files carry.
    pub const BYTE_ORDER_MARK: char = '\u{feff}';
    /// Extension of the catalog files.
    pub const CATALOG_EXTENSION: &'static str = "xml";
    /// Suffix that, after the root element's local name, names its type code element.
    pub const TYPE_CODE_SUFFIX: &'static str = "TypeCode";
}

/// Values of the calendar functions.
pub struct CalendarUnits;

impl CalendarUnits {
    /// Seconds in a minute.
    pub const SECONDS_PER_MINUTE: i64 = 60;
    /// Seconds in an hour.
    pub const SECONDS_PER_HOUR: i64 = 3_600;
    /// Seconds in a day.
    pub const SECONDS_PER_DAY: i64 = 86_400;
    /// Layout of a date.
    pub const DATE_LAYOUT: &'static str = "%Y-%m-%d";
    /// Layout of a date and time without its offset.
    pub const DATE_TIME_LAYOUT: &'static str = "%Y-%m-%dT%H:%M:%S%.f";
    /// Length of a date.
    pub const DATE_LENGTH: usize = 10;
    /// Offset spelling of UTC.
    pub const UTC_DESIGNATOR: &'static str = "Z";
}

/// How the rules name the files of a pack, wherever they first ran.
pub struct ResourcePaths;

impl ResourcePaths {
    /// Scheme DataPower uses for files on the appliance.
    pub const LOCAL_SCHEME: &'static str = "local:///";
    /// Directory every rule file lives under, on DataPower, in SFS and in a pack.
    pub const COMMONS: &'static str = "commons";
    /// The same directory as a path prefix.
    pub const COMMONS_PREFIX: &'static str = "commons/";
    /// Directory of a pack holding what ublguard wrote because the tax authority does not publish it.
    pub const RECONSTRUCTED: &'static str = "reconstructed";
    /// Prefix of a relative path to the parent directory.
    pub const PARENT_PREFIX: &'static str = "../";
    /// Prefix of a relative path to the same directory.
    pub const CURRENT_PREFIX: &'static str = "./";
}

/// Words of XPath 1.0 that are operators, never function names.
pub struct XPathOperators;

impl XPathOperators {
    /// Operator names that may stand before an opening parenthesis.
    pub const NAMED: [&'static str; 4] = ["and", "or", "div", "mod"];
}
