{
module Parser where
import Lexer
}

%name parser
%tokentype { Token }
%error { parseError }

%token
    num     { TokNum $$ }
    var     { TokVar $$ }
    true    { TokTrue }
    false   { TokFalse }
    '+'     { TokSum }
    '-'     { TokSub }
    '*'     { TokMult }
    '&&'    { TokAnd }
    '||'    { TokOr }
    '!'     { TokNot }
    '=='    { TokEq }
    '<'     { TokLt }
    '>'     { TokGt }
    if      { TokIf }
    then    { TokThen }
    else    { TokElse }
    '\\'    { TokLam }
    ':'     { TokColon }
    '->'    { TokArrow }
    let     { TokLet }
    '='     { TokAssign }
    in      { TokIn }
    Int     { TokTInt }
    Bool    { TokTBool }
    '('     { TokOpenPar }
    ')'     { TokClosePar }
    nil     { TokNil }
    cons    { TokCons }
    head    { TokHead }
    tail    { TokTail }
    isnil   { TokIsNil }
    '['     { TokOpenBr }
    ']'     { TokCloseBr }

-- Precedência: da MENOR (primeira linha) para a MAIOR (última).
-- 'in', 'else' e '->' têm a menor precedência: o corpo de um
-- let/if/lambda se estende o mais à direita possível. Assim,
-- \x : Int -> x + 1 vira  \x : Int -> (x + 1).
%nonassoc in else '->'
%left '||'
%left '&&'
%nonassoc '==' '<' '>'
%left '+' '-'
%left '*'
%right '!'

%%

-- Camada 1: construções com operadores e palavras-chave
Exp : '\\' var ':' Type '->' Exp      { Lam $2 $4 $6 }
    | let var '=' Exp in Exp          { Let $2 $4 $6 }
    | if Exp then Exp else Exp        { If $2 $4 $6 }
    | Exp '+' Exp                     { Sum $1 $3 }
    | Exp '-' Exp                     { Sub $1 $3 }
    | Exp '*' Exp                     { Mult $1 $3 }
    | Exp '&&' Exp                    { And $1 $3 }
    | Exp '||' Exp                    { Or $1 $3 }
    | Exp '==' Exp                    { Equal $1 $3 }
    | Exp '<' Exp                     { Lt $1 $3 }
    | Exp '>' Exp                     { Gt $1 $3 }
    | '!' Exp                         { Not $2 }
    | App                             { $1 }

-- Camada 2: aplicação (justaposição, associativa à esquerda:
-- f x y = (f x) y) e as operações de lista
App : App Atom                        { App $1 $2 }
    | cons Atom Atom                  { Cons $2 $3 }
    | head Atom                       { Head $2 }
    | tail Atom                       { Tail $2 }
    | isnil Atom                      { IsNil $2 }
    | Atom                            { $1 }

-- Camada 3: expressões atômicas
Atom : num                            { Num $1 }
     | true                           { Boolean True }
     | false                          { Boolean False }
     | var                            { Var $1 }
     | nil '[' Type ']'               { Nil $3 }
     | '(' Exp ')'                    { $2 }

-- Tipos. O tipo função fica obrigatoriamente entre parênteses,
-- senão em  \x : Int -> Int -> x  não daria para saber qual '->'
-- pertence ao tipo e qual separa o corpo da lambda.
Type : Int                            { TInt }
     | Bool                           { TBool }
     | '(' Type '->' Type ')'         { TFun $2 $4 }
     | '[' Type ']'                   { TList $2 }

{
parseError :: [Token] -> a
parseError [] = errorWithoutStackTrace "Erro sintatico: fim inesperado da entrada"
parseError (t:_) = errorWithoutStackTrace ("Erro sintatico: token inesperado " ++ show t)
}
