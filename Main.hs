module Main where 

import Lexer
import Parser
import TypeChecker
import Interpreter

-- Pipeline: texto -> tokens -> AST -> checagem de tipos -> avaliação
main :: IO ()
main = getContents >>= print . eval . typecheck . parser . lexer 

-- Versão que mostra cada passo da avaliação (boa para a demonstração):
-- main = getContents >>= mapM_ print . execute . typecheck . parser . lexer
