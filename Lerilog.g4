grammar Lerilog;

// ============================================================================
// PARSER RULES
// ============================================================================

contractDef
    : CONTRACT legalIdentifier '{' contractElement* '}' EOF
    ;

contractElement
    : declaration
    | clauseDef
    | executionBlock
    | verificationStmt
    ;

clauseDef
    : CLAUSE STRING_LITERAL '{' clauseElement* '}'
    ;

clauseElement
    : declaration
    | executionBlock
    | verificationStmt
    ;

declaration
    : DECLARE modifier typeSpec legalIdentifier (AS STRING_LITERAL)? ('=' expression)?
    ;

modifier
    : INPUT
    | OUTPUT
    | INTERNAL
    ;

typeSpec
    : PARTY                                                      # PartyType
    | FACT                                                       # FactType
    | NUMBER                                                     # NumberType
    | CLOCK                                                      # ClockType
    | STATUS legalIdentifier ('{' legalIdentifierList '}')?      # StatusType
    | hohfeldianType                                             # HohfeldType
    ;

hohfeldianType
    : (DUTY | POWER | PRIVILEGE | IMMUNITY) '(' legalIdentifier ',' legalIdentifier ')'
    ;

legalIdentifierList
    : legalIdentifier (',' legalIdentifier)*
    ;

executionBlock
    : alwaysBlock
    | everyBlock
    ;

alwaysBlock
    : ALWAYS '{' statement* '}'
    ;

everyBlock
    : EVERY INTEGER_LITERAL timeUnit '{' statement* '}'
    ;

timeUnit
    : SECOND | SECONDS | MINUTE | MINUTES | HOUR | HOURS | DAY | DAYS
    ;

statement
    : assignmentStmt
    | conditionalStmt
    ;

// Mandatory Type Reaffirmation enforced in grammar:
assignmentStmt
    : typeSpec legalIdentifier '=' expression
    ;

// Mandatory curly braces enforced in grammar:
conditionalStmt
    : IF expression '{' statement* '}' (ELSE IF expression '{' statement* '}')* (ELSE '{' statement* '}')?
    ;

verificationStmt
    : PRESUME expression                                         # PresumeStmt
    | PRINCIPLE expression                                       # PrincipleStmt
    | REACHABLE expression                                       # ReachableStmt
    ;

// ----------------------------------------------------------------------------
// EXPRESSION HIERARCHY (Precedence: implies < xor < or < and < not < rel < add < mul)
// ----------------------------------------------------------------------------

expression
    : logicalImpliesExpr
    ;

logicalImpliesExpr
    : xorExpr (IMPLIES xorExpr)*
    ;

xorExpr
    : orExpr (XOR orExpr)*
    ;

orExpr
    : andExpr (OR andExpr)*
    ;

andExpr
    : notExpr (AND notExpr)*
    ;

notExpr
    : NOT notExpr                                                # LogicalNotExpr
    | relationalExpr                                             # RelationalPass
    ;

relationalExpr
    : additiveExpr (relationalOp additiveExpr)*
    ;

relationalOp
    : EQ | NEQ | LT | LTE | GT | GTE
    ;

// Pure + and - only:
additiveExpr
    : multiplicativeExpr ((PLUS | MINUS) multiplicativeExpr)*
    ;

// Pure * and / only (NO % allowed as binary operator!):
multiplicativeExpr
    : primaryExpr ((STAR | SLASH) primaryExpr)*
    ;

primaryExpr
    : typeSpec legalIdentifier                                   # TypedVariableExpr
    | STATUS legalIdentifier COLONCOLON legalIdentifier          # StatusEnumVariantExpr
    | numericLiteral                                             # NumberLiteralExpr
    | TRUE                                                       # TrueLiteralExpr
    | FALSE                                                      # FalseLiteralExpr
    | mathCall                                                   # MathLibraryCallExpr
    | '(' expression ')'                                         # ParenthesizedExpr
    ;

// Number literal with OPTIONAL '%' suffix (e.g., 5.25%, 1%, 100%):
numericLiteral
    : (DECIMAL_LITERAL | INTEGER_LITERAL) PERCENT?
    ;

// Modulo is handled cleanly through the math library: math.mod(a, b)
mathCall
    : MATH_PREFIX legalIdentifier '(' (expression (',' expression)*)? ')'
    ;

legalIdentifier
    : LEGAL_ID
    ;

// ============================================================================
// LEXER RULES
// ============================================================================

// 1. Structure & Modularity
CONTRACT   : 'contract' ;
CLAUSE     : 'clause' ;
DECLARE    : 'declare' ;
AS         : 'as' ;
INPUT      : 'input' ;
OUTPUT     : 'output' ;
INTERNAL   : 'internal' ;

// 2. Actors & Data Types
PARTY      : 'party' ;
FACT       : 'fact' ;
STATUS     : 'status' ;
NUMBER     : 'number' ;
CLOCK      : 'clock' ;

// 3. Hohfeldian Modalities
DUTY       : 'duty' ;
POWER      : 'power' ;
PRIVILEGE  : 'privilege' ;
IMMUNITY   : 'immunity' ;

// 4. Time & Execution
ALWAYS     : 'always' ;
EVERY      : 'every' ;
IF         : 'if' ;
ELSE       : 'else' ;

// 5. Formal Verification Trinity
PRESUME    : 'presume' ;
PRINCIPLE  : 'principle' ;
REACHABLE  : 'reachable' ;

// 6. Propositional Operators
AND        : 'and' ;
OR         : 'or' ;
XOR        : 'xor' ;
NOT        : 'not' ;
IMPLIES    : 'implies' ;

// 7. Boolean Literals
TRUE       : 'true' ;
FALSE      : 'false' ;

// 8. Uniform Temporal Units
SECOND     : 'second' ;
SECONDS    : 'seconds' ;
MINUTE     : 'minute' ;
MINUTES    : 'minutes' ;
HOUR       : 'hour' ;
HOURS      : 'hours' ;
DAY        : 'day' ;
DAYS       : 'days' ;

// 9. Standard Math Library Namespace
MATH_PREFIX: 'math.' ;

// 10. Operators & Delimiters
COLONCOLON : '::' ;
ASSIGN     : '=' ;
EQ         : '==' ;
NEQ        : '!=' ;
LTE        : '<=' ;
GTE        : '>=' ;
LT         : '<' ;
GT         : '>' ;
PLUS       : '+' ;
MINUS      : '-' ;
STAR       : '*' ;
SLASH      : '/' ;
PERCENT    : '%' ;   // Suffix modifier ONLY for numbers!
LBRACE     : '{' ;
RBRACE     : '}' ;
LPAREN     : '(' ;
RPAREN     : ')' ;
COMMA      : ',' ;

// ----------------------------------------------------------------------------
// LITERALS & IDENTIFIERS (With Universal Unicode Support)
// ----------------------------------------------------------------------------

DECIMAL_LITERAL
    : [0-9]+ '.' [0-9]+
    ;

INTEGER_LITERAL
    : [0-9]+
    ;

STRING_LITERAL
    : '"' (~["\r\n\\] | '\\' .)* '"'
    ;

// Unicode fragments covering all global alphabets (Chinese, Japanese, Greek, Latin, Cyrillic, etc.)
fragment UNICODE_LETTER : [\p{L}] ;
fragment UNICODE_DIGIT  : [\p{Nd}] ;
fragment ID_CHAR        : (UNICODE_LETTER | UNICODE_DIGIT | '_') ;

// Legal Identifiers: Allows dots inside names (e.g., s.2.1.negligence, 1.1.paid, 条款.1.已付款)
LEGAL_ID
    : ID_CHAR+ ('.' ID_CHAR+)*
    ;

// ----------------------------------------------------------------------------
// WHITESPACE & COMMENTS
// ----------------------------------------------------------------------------

WS
    : [ \t\r\n]+ -> skip
    ;

LINE_COMMENT
    : '//' ~[\r\n]* -> skip
    ;

BLOCK_COMMENT
    : '/*' .*? '*/' -> skip
    ;
