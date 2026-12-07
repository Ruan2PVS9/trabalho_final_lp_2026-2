module TypeChecker where

import Lexer

-- ============================================================
-- CONTEXTO DE TIPOS (Γ): associa cada variável ao seu tipo
-- ============================================================
type Ctx = [(Id, Ty)]

lookupType :: Id -> Ctx -> Either String Ty
lookupType x ctx = case lookup x ctx of
  Just t  -> Right t
  Nothing -> Left $ "Erro: variavel nao declarada '" ++ x ++ "'"

-- Mostra o tipo com a mesma sintaxe usada nos programas
-- (Int, Bool, (Int -> Bool), [Int]), deixando as mensagens
-- de erro mais legíveis do que o 'show' da AST.
-- Obs.: as mensagens de erro não usam acentos para evitar
-- problemas de codificação no terminal do Windows.
showTy :: Ty -> String
showTy TInt         = "Int"
showTy TBool        = "Bool"
showTy (TFun t1 t2) = "(" ++ showTy t1 ++ " -> " ++ showTy t2 ++ ")"
showTy (TList t)    = "[" ++ showTy t ++ "]"

-- Regra genérica dos operadores binários:
--   Γ ⊢ e1 : tIn    Γ ⊢ e2 : tIn
--   -----------------------------
--       Γ ⊢ e1 op e2 : tOut
binOp :: Ctx -> String -> Ty -> Ty -> Expr -> Expr -> Either String Ty
binOp ctx op tIn tOut e1 e2 = do
    t1 <- inferType ctx e1
    t2 <- inferType ctx e2
    if t1 == tIn && t2 == tIn
      then Right tOut
      else Left $ "Erro: o operador '" ++ op ++ "' exige dois operandos do tipo "
                  ++ showTy tIn ++ ". Recebido: " ++ showTy t1 ++ " e " ++ showTy t2

-- ============================================================
-- INFERÊNCIA DE TIPOS:  Γ ⊢ e : T
-- ============================================================
inferType :: Ctx -> Expr -> Either String Ty
-- Constantes
inferType _ (Num _)     = Right TInt
inferType _ (Boolean _) = Right TBool
-- Aritmética:  Int x Int -> Int
inferType ctx (Sum e1 e2)  = binOp ctx "+" TInt TInt e1 e2
inferType ctx (Sub e1 e2)  = binOp ctx "-" TInt TInt e1 e2
inferType ctx (Mult e1 e2) = binOp ctx "*" TInt TInt e1 e2
-- Lógica:  Bool x Bool -> Bool
inferType ctx (And e1 e2) = binOp ctx "&&" TBool TBool e1 e2
inferType ctx (Or e1 e2)  = binOp ctx "||" TBool TBool e1 e2
inferType ctx (Not e) = do
    t <- inferType ctx e
    if t == TBool
      then Right TBool
      else Left $ "Erro: o operador '!' exige um Bool. Recebido: " ++ showTy t
-- Relacionais:  Int x Int -> Bool
inferType ctx (Equal e1 e2) = binOp ctx "==" TInt TBool e1 e2
inferType ctx (Lt e1 e2)    = binOp ctx "<" TInt TBool e1 e2
inferType ctx (Gt e1 e2)    = binOp ctx ">" TInt TBool e1 e2
-- If: condição Bool e os dois ramos com o mesmo tipo
inferType ctx (If e1 e2 e3) = do
    tCond <- inferType ctx e1
    tThen <- inferType ctx e2
    tElse <- inferType ctx e3
    if tCond /= TBool
      then Left $ "Erro: a condicao do 'if' deve ser Bool. Recebido: " ++ showTy tCond
      else if tThen /= tElse
             then Left $ "Erro: os ramos do 'if' devem ter o mesmo tipo. Recebido: "
                         ++ showTy tThen ++ " e " ++ showTy tElse
             else Right tThen
-- Cálculo lambda
inferType ctx (Var x) = lookupType x ctx
--   Γ, x : T1 ⊢ e : T2
--   ---------------------------
--   Γ ⊢ \x : T1 -> e : T1 -> T2
inferType ctx (Lam x tArg body) = do
    let ctx' = (x, tArg) : ctx
    tBody <- inferType ctx' body
    return (TFun tArg tBody)
--   Γ ⊢ e1 : T1 -> T2    Γ ⊢ e2 : T1
--   --------------------------------
--           Γ ⊢ e1 e2 : T2
inferType ctx (App e1 e2) = do
    tFun <- inferType ctx e1
    tArg <- inferType ctx e2
    case tFun of
      (TFun tIn tOut) ->
        if tIn == tArg
          then Right tOut
          else Left $ "Erro: tipo de argumento incorreto. Esperado: "
                      ++ showTy tIn ++ " Recebido: " ++ showTy tArg
      _ -> Left $ "Erro: tentativa de aplicar algo que nao e funcao (tipo "
                  ++ showTy tFun ++ ")"
-- Let: o tipo de e1 entra no contexto ao checar e2
--   Γ ⊢ e1 : T1    Γ, x : T1 ⊢ e2 : T2
--   ----------------------------------
--     Γ ⊢ let x = e1 in e2 : T2
inferType ctx (Let x e1 e2) = do
    t1 <- inferType ctx e1
    inferType ((x, t1) : ctx) e2

-- ============================================================
-- Funcionalidade nova: Listas
-- As listas são homogêneas: todos os elementos têm o mesmo
-- tipo T, e a lista tem tipo [T]. Por isso a lista vazia
-- carrega o tipo dos elementos (nil [T]).
-- ============================================================
--   -------------------
--   Γ ⊢ nil [T] : [T]
inferType _ (Nil t) = Right (TList t)
--   Γ ⊢ e1 : T    Γ ⊢ e2 : [T]
--   --------------------------
--     Γ ⊢ cons e1 e2 : [T]
inferType ctx (Cons e1 e2) = do
    tElem  <- inferType ctx e1
    tLista <- inferType ctx e2
    case tLista of
      TList t
        | t == tElem -> Right (TList t)
        | otherwise  -> Left $ "Erro: 'cons' nao pode adicionar um elemento do tipo "
                               ++ showTy tElem ++ " em uma lista do tipo " ++ showTy tLista
      _ -> Left $ "Erro: o segundo argumento de 'cons' deve ser uma lista. Recebido: "
                  ++ showTy tLista
--   Γ ⊢ e : [T]
--   -------------------
--   Γ ⊢ isnil e : Bool
inferType ctx (IsNil e) = do
    _ <- esperaLista ctx "isnil" e
    return TBool
--   Γ ⊢ e : [T]
--   ---------------
--   Γ ⊢ head e : T
inferType ctx (Head e) = esperaLista ctx "head" e
--   Γ ⊢ e : [T]
--   -----------------
--   Γ ⊢ tail e : [T]
inferType ctx (Tail e) = do
    t <- esperaLista ctx "tail" e
    return (TList t)

-- Verifica que 'e' é uma lista e devolve o tipo dos seus
-- elementos. Usada por isnil, head e tail.
esperaLista :: Ctx -> String -> Expr -> Either String Ty
esperaLista ctx op e = do
    t <- inferType ctx e
    case t of
      TList tElem -> Right tElem
      _ -> Left $ "Erro: '" ++ op ++ "' espera uma lista. Recebido: " ++ showTy t

-- ============================================================
-- Ponto de entrada: só deixa o programa seguir para o
-- interpretador se ele estiver bem tipado.
-- ============================================================
typecheck :: Expr -> Expr
typecheck e = case inferType [] e of
                Right _  -> e
                Left err -> errorWithoutStackTrace ("Type error: " ++ err)
