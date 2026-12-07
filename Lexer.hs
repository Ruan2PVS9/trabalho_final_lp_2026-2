module Lexer where

import Data.Char (isDigit, isSpace, isAlpha, isAlphaNum)

type Id = String

-- ============================================================
-- TOKENS (análise léxica)
-- ============================================================
data Token = TokNum Int
           | TokTrue
           | TokFalse
           | TokVar String
           -- operadores aritméticos
           | TokSum
           | TokSub
           | TokMult
           -- operadores lógicos
           | TokAnd
           | TokOr
           | TokNot
           -- operadores relacionais
           | TokEq
           | TokLt
           | TokGt
           -- if-then-else
           | TokIf
           | TokThen
           | TokElse
           -- lambda:  \x : T -> e
           | TokLam
           | TokColon
           | TokArrow
           -- let x = e1 in e2
           | TokLet
           | TokAssign
           | TokIn
           -- nomes de tipos
           | TokTInt
           | TokTBool
           -- agrupamento
           | TokOpenPar
           | TokClosePar
           -- Funcionalidade nova: Listas
           | TokNil
           | TokCons
           | TokHead
           | TokTail
           | TokIsNil
           | TokOpenBr
           | TokCloseBr
           deriving (Show, Eq)

-- ============================================================
-- ÁRVORE DE SINTAXE ABSTRATA (AST)
-- ============================================================
data Expr = Num Int
          | Boolean Bool
          -- aritmética
          | Sum Expr Expr
          | Sub Expr Expr
          | Mult Expr Expr
          -- lógica
          | And Expr Expr
          | Or Expr Expr
          | Not Expr
          -- relacionais
          | Equal Expr Expr
          | Lt Expr Expr
          | Gt Expr Expr
          | If Expr Expr Expr
          -- cálculo lambda
          | Var Id
          | Lam Id Ty Expr
          | App Expr Expr
          | Let Id Expr Expr
          -- Funcionalidade nova: Listas
          | Nil Ty              -- lista vazia com elementos do tipo Ty
          | Cons Expr Expr      -- cabeça e cauda
          | IsNil Expr          -- testa se a lista é vazia
          | Head Expr           -- primeiro elemento
          | Tail Expr           -- lista sem o primeiro elemento
          deriving (Show, Eq)

data Ty = TInt
        | TBool
        | TFun Ty Ty
        | TList Ty
        deriving (Show, Eq)

-- ============================================================
-- LEXER
-- ============================================================
-- Os símbolos de 2 caracteres vêm ANTES dos de 1 caractere,
-- porque o Haskell testa os padrões em ordem: se '-' viesse
-- primeiro, "->" viraria TokSub seguido de TokGt.
lexer :: String -> [Token]
lexer [] = []
lexer ('-':'>':cs) = TokArrow : lexer cs
lexer ('=':'=':cs) = TokEq : lexer cs
lexer ('&':'&':cs) = TokAnd : lexer cs
lexer ('|':'|':cs) = TokOr : lexer cs
lexer ('+':cs) = TokSum : lexer cs
lexer ('-':cs) = TokSub : lexer cs
lexer ('*':cs) = TokMult : lexer cs
lexer ('!':cs) = TokNot : lexer cs
lexer ('<':cs) = TokLt : lexer cs
lexer ('>':cs) = TokGt : lexer cs
lexer ('=':cs) = TokAssign : lexer cs
lexer ('\\':cs) = TokLam : lexer cs
lexer (':':cs) = TokColon : lexer cs
lexer ('(':cs) = TokOpenPar : lexer cs
lexer (')':cs) = TokClosePar : lexer cs
lexer ('[':cs) = TokOpenBr : lexer cs
lexer (']':cs) = TokCloseBr : lexer cs
lexer (c:cs) | isSpace c = lexer cs
             | isDigit c = lexNum (c:cs)
             | isAlpha c = lexKW (c:cs)
             | otherwise = errorWithoutStackTrace ("Erro lexico: caracter invalido '" ++ [c] ++ "'")

lexNum :: String -> [Token]
lexNum cs = case span isDigit cs of
              (numStr, rest) -> TokNum (read numStr) : lexer rest

-- Lê uma palavra inteira e decide se é palavra reservada
-- ou identificador (nome de variável).
lexKW :: String -> [Token]
lexKW cs = case span isAlphaNum cs of
  ("true", rest)  -> TokTrue  : lexer rest
  ("false", rest) -> TokFalse : lexer rest
  ("if", rest)    -> TokIf    : lexer rest
  ("then", rest)  -> TokThen  : lexer rest
  ("else", rest)  -> TokElse  : lexer rest
  ("let", rest)   -> TokLet   : lexer rest
  ("in", rest)    -> TokIn    : lexer rest
  ("Int", rest)   -> TokTInt  : lexer rest
  ("Bool", rest)  -> TokTBool : lexer rest
  ("nil", rest)   -> TokNil   : lexer rest
  ("cons", rest)  -> TokCons  : lexer rest
  ("head", rest)  -> TokHead  : lexer rest
  ("tail", rest)  -> TokTail  : lexer rest
  ("isnil", rest) -> TokIsNil : lexer rest
  (name, rest)    -> TokVar name : lexer rest
