module Interpreter where

import Lexer

-- ============================================================
-- VALORES: expressões que já terminaram de ser avaliadas
-- ============================================================
isValue :: Expr -> Bool
isValue (Num _)      = True
isValue (Boolean _)  = True
isValue (Lam _ _ _)  = True
isValue (Nil _)      = True
isValue (Cons v vs)  = isValue v && isValue vs
isValue _            = False

-- ============================================================
-- SUBSTITUIÇÃO: subst e x v  =  e[x := v]
-- ============================================================
subst :: Expr -> Id -> Expr -> Expr 
subst (Var y) x v 
  | x == y    = v 
  | otherwise = Var y
subst (App e1 e2) x v = App (subst e1 x v) (subst e2 x v)
subst (Lam y t body) x v
  | x == y    = Lam y t body        -- x foi "sombreado" pelo parâmetro: não substitui
  | otherwise = Lam y t (subst body x v)
subst (Let y e1 e2) x v
  | x == y    = Let y (subst e1 x v) e2 
  | otherwise = Let y (subst e1 x v) (subst e2 x v)
subst (Sum e1 e2) x v   = Sum (subst e1 x v) (subst e2 x v)
subst (Sub e1 e2) x v   = Sub (subst e1 x v) (subst e2 x v)
subst (Mult e1 e2) x v  = Mult (subst e1 x v) (subst e2 x v)
subst (And e1 e2) x v   = And (subst e1 x v) (subst e2 x v)
subst (Or e1 e2) x v    = Or (subst e1 x v) (subst e2 x v)
subst (Not e) x v       = Not (subst e x v)
subst (Equal e1 e2) x v = Equal (subst e1 x v) (subst e2 x v)
subst (Lt e1 e2) x v    = Lt (subst e1 x v) (subst e2 x v)
subst (Gt e1 e2) x v    = Gt (subst e1 x v) (subst e2 x v)
subst (If e1 e2 e3) x v = If (subst e1 x v) (subst e2 x v) (subst e3 x v)
-- Listas
subst (Cons e1 e2) x v  = Cons (subst e1 x v) (subst e2 x v)
subst (IsNil e) x v     = IsNil (subst e x v)
subst (Head e) x v      = Head (subst e x v)
subst (Tail e) x v      = Tail (subst e x v)
subst e _ _ = e 

-- ============================================================
-- SEMÂNTICA OPERACIONAL SMALL-STEP (call-by-value)
-- Padrão para operadores binários:
--   1) os dois lados são valores  -> calcula
--   2) só o esquerdo é valor      -> um passo no direito
--   3) caso contrário             -> um passo no esquerdo
-- ============================================================
step :: Expr -> Expr
-- Aritmética
step (Sum (Num n1) (Num n2))  = Num (n1 + n2)
step (Sum v e2) | isValue v   = Sum v (step e2)
step (Sum e1 e2)              = Sum (step e1) e2
step (Sub (Num n1) (Num n2))  = Num (n1 - n2)
step (Sub v e2) | isValue v   = Sub v (step e2)
step (Sub e1 e2)              = Sub (step e1) e2
step (Mult (Num n1) (Num n2)) = Num (n1 * n2)
step (Mult v e2) | isValue v  = Mult v (step e2)
step (Mult e1 e2)             = Mult (step e1) e2
-- Lógica (com curto-circuito)
step (And (Boolean False) _)  = Boolean False
step (And (Boolean True) e2)  = e2
step (And e1 e2)              = And (step e1) e2
step (Or (Boolean True) _)    = Boolean True
step (Or (Boolean False) e2)  = e2
step (Or e1 e2)               = Or (step e1) e2
step (Not (Boolean b))        = Boolean (not b)
step (Not e)                  = Not (step e)
-- Relacionais
step (Equal (Num n1) (Num n2)) = Boolean (n1 == n2)
step (Equal v e2) | isValue v  = Equal v (step e2)
step (Equal e1 e2)             = Equal (step e1) e2
step (Lt (Num n1) (Num n2))    = Boolean (n1 < n2)
step (Lt v e2) | isValue v     = Lt v (step e2)
step (Lt e1 e2)                = Lt (step e1) e2
step (Gt (Num n1) (Num n2))    = Boolean (n1 > n2)
step (Gt v e2) | isValue v     = Gt v (step e2)
step (Gt e1 e2)                = Gt (step e1) e2
-- If
step (If (Boolean True) e2 _)  = e2
step (If (Boolean False) _ e3) = e3
step (If e1 e2 e3)             = If (step e1) e2 e3
-- Aplicação: só substitui quando o argumento já é valor
step (App (Lam x _ body) v) | isValue v = subst body x v
step (App v e2) | isValue v             = App v (step e2)
step (App e1 e2)                        = App (step e1) e2
-- Let: avalia e1 até virar valor, depois substitui em e2
step (Let x v e2) | isValue v = subst e2 x v
step (Let x e1 e2)            = Let x (step e1) e2
-- Listas
step (Cons v e2) | isValue v          = Cons v (step e2)
step (Cons e1 e2)                     = Cons (step e1) e2
step (IsNil (Nil _))                  = Boolean True
step (IsNil (Cons v vs)) | isValue (Cons v vs) = Boolean False
step (IsNil e)                        = IsNil (step e)
step (Head (Nil _))                   = errorWithoutStackTrace "Erro de execucao: head de lista vazia"
step (Head (Cons v vs)) | isValue (Cons v vs)  = v
step (Head e)                         = Head (step e)
step (Tail (Nil _))                   = errorWithoutStackTrace "Erro de execucao: tail de lista vazia"
step (Tail (Cons v vs)) | isValue (Cons v vs)  = vs
step (Tail e)                         = Tail (step e)
step e = e

-- Avalia até chegar em um valor (ou travar)
eval :: Expr -> Expr
eval e
  | isValue e     = e
  | step e == e   = e
  | otherwise     = eval (step e)

execute :: Expr -> [Expr]
execute e | step e == e = [e] 
          | otherwise   = e : execute (step e) 
