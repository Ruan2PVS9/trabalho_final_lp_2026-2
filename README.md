# Trabalho Final — Linguagens de Programação (2026-2)

Curso de Ciência da Computação — UFFS, Campus Chapecó
Prof.: Samuel da Silva Feitosa

**Integrantes:**
- Carlos Eduardo Thomas
- Ruan Pablo Vitkoski de Souza

Interpretador do Lambda Cálculo tipado desenvolvido em aula, estendido com a
funcionalidade de **Listas**, passando por todas as etapas: análise léxica,
sintática (Happy), checagem de tipos e avaliação (semântica operacional small-step).

---

## Funcionalidade escolhida: Listas

Listas são uma das estruturas de dados mais básicas das linguagens funcionais
(Haskell, OCaml, Lisp, ML). Escolhemos essa funcionalidade porque:

- é a primeira estrutura de dados **recursiva** da linguagem: uma lista é vazia
  (`nil`) ou um elemento seguido de outra lista (`cons`);
- exige um **novo construtor de tipo** (`[T]`), o que mostra como o sistema de
  tipos cresce junto com a linguagem;
- combina bem com o cálculo lambda: é possível guardar funções em listas e
  passar listas para funções.

As listas são **homogêneas**: todos os elementos têm o mesmo tipo `T` e a lista
tem tipo `[T]`. Por isso a lista vazia informa o tipo dos elementos: `nil [Int]`.

### Operações

| Sintaxe           | Significado                              | Tipo                         |
|-------------------|------------------------------------------|------------------------------|
| `nil [T]`         | lista vazia de elementos do tipo `T`      | `[T]`                        |
| `cons e1 e2`      | adiciona `e1` no início da lista `e2`     | `e1 : T`, `e2 : [T]` → `[T]` |
| `head e`          | primeiro elemento da lista               | `[T]` → `T`                  |
| `tail e`          | lista sem o primeiro elemento            | `[T]` → `[T]`                |
| `isnil e`         | testa se a lista é vazia                 | `[T]` → `Bool`               |

Exemplo: a lista `[1, 2, 3]` é escrita como `cons 1 (cons 2 (cons 3 nil [Int]))`.

---

## Estrutura do projeto

| Arquivo          | Conteúdo                                                        |
|------------------|-----------------------------------------------------------------|
| `Lexer.hs`       | Tokens, AST (`Expr`), tipos (`Ty`) e o analisador léxico         |
| `Parser.y`       | Gramática para o Happy (gera `Parser.hs`)                        |
| `TypeChecker.hs` | Regras de tipo e mensagens de erro                              |
| `Interpreter.hs` | Valores, substituição e semântica small-step (`step`/`eval`)     |
| `Main.hs`        | Pipeline: texto → tokens → AST → checagem de tipos → avaliação   |
| `exemplos/`      | Programas de exemplo (corretos e com erro)                      |

---

## Como executar

Requisitos: [GHC](https://www.haskell.org/ghcup/) e [Happy](https://haskell-happy.readthedocs.io/)
(testado com GHC 9.10.3 e Happy 2.2). O Happy não vem junto com o GHCup;
para instalar: `cabal update && cabal install happy`.

```sh
# 1) gerar o parser a partir da gramática
happy Parser.y

# 2a) rodar direto um exemplo
runghc Main.hs < exemplos/04_head_tail.txt

# 2b) ou compilar e rodar
ghc Main.hs -o lambda
./lambda < exemplos/04_head_tail.txt
```

O programa é lido da entrada padrão e o resultado final é impresso como a AST
do valor (ex.: `Num 30`). Em `Main.hs` há uma versão comentada de `main` que
imprime **cada passo** da avaliação, útil para a demonstração.

---

## Sintaxe da linguagem

```
e ::= n | true | false | x
    | e + e | e - e | e * e
    | e && e | e || e | !e
    | e == e | e < e | e > e
    | if e then e else e
    | \x : T -> e              (lambda)
    | e e                      (aplicação)
    | let x = e in e
    | nil [T] | cons e e | head e | tail e | isnil e

T ::= Int | Bool | (T -> T) | [T]
```

O tipo função precisa estar entre parênteses (`(Int -> Int)`), para não
confundir a seta do tipo com a seta que separa o corpo da lambda.

---

## Etapas da implementação

### 1. Análise léxica (`Lexer.hs`)

Novos tokens: `TokNil`, `TokCons`, `TokHead`, `TokTail`, `TokIsNil` (palavras
reservadas `nil`, `cons`, `head`, `tail`, `isnil`) e `TokOpenBr`/`TokCloseBr`
(`[` e `]`, usados no tipo `[T]` e em `nil [T]`).

### 2. Análise sintática (`Parser.y`, Happy)

A gramática é dividida em três camadas, da menor para a maior precedência:

- `Exp`: lambda, `let`, `if` e operadores binários/unários;
- `App`: aplicação por justaposição (associativa à esquerda) e as operações
  `cons Atom Atom`, `head Atom`, `tail Atom`, `isnil Atom`;
- `Atom`: números, booleanos, variáveis, `nil [T]` e expressões entre parênteses.

Na regra `Type` foi adicionada a alternativa `'[' Type ']'` → `TList`.

### 3. Árvore de Sintaxe Abstrata (`Lexer.hs`)

```haskell
data Expr = ...
          | Nil Ty         -- lista vazia com elementos do tipo Ty
          | Cons Expr Expr -- cabeça e cauda
          | IsNil Expr
          | Head Expr
          | Tail Expr

data Ty = TInt | TBool | TFun Ty Ty | TList Ty
```

### 4. Checagem de tipos (`TypeChecker.hs`)

`inferType :: Ctx -> Expr -> Either String Ty` cobre todas as construções da
linguagem. Regras da funcionalidade nova:

```
                           Γ ⊢ e1 : T    Γ ⊢ e2 : [T]
 ------------------        --------------------------
 Γ ⊢ nil [T] : [T]           Γ ⊢ cons e1 e2 : [T]

   Γ ⊢ e : [T]              Γ ⊢ e : [T]              Γ ⊢ e : [T]
 ---------------          ----------------        ------------------
 Γ ⊢ head e : T           Γ ⊢ tail e : [T]        Γ ⊢ isnil e : Bool
```

Também foram completadas as regras que faltavam do conteúdo de aula
(`-`, `*`, `&&`, `||`, `!`, `<`, `>` e `let`).

Mensagens de erro (os tipos aparecem na mesma sintaxe dos programas):

| Situação                                    | Mensagem                                                                     |
|---------------------------------------------|------------------------------------------------------------------------------|
| `cons` com elemento de tipo diferente       | `'cons' nao pode adicionar um elemento do tipo Bool em uma lista do tipo [Int]` |
| `cons` cujo 2º argumento não é lista        | `o segundo argumento de 'cons' deve ser uma lista. Recebido: Int`            |
| `head`/`tail`/`isnil` em algo que não é lista | `'head' espera uma lista. Recebido: Int`                                   |
| argumento de função com tipo errado         | `tipo de argumento incorreto. Esperado: [Int] Recebido: [Bool]`              |
| operador com operandos errados              | `o operador '+' exige dois operandos do tipo Int. Recebido: Int e Bool`      |
| condição do `if` / ramos diferentes         | `a condicao do 'if' deve ser Bool...` / `os ramos do 'if' devem ter o mesmo tipo...` |
| variável livre                              | `variavel nao declarada 'x'`                                                 |

### 5. Interpretador (`Interpreter.hs`)

Semântica operacional small-step com estratégia call-by-value.

- **Valores:** `nil [T]` e `cons v1 v2` quando `v1` e `v2` são valores.
- **Regras de redução:**

```
 e1 → e1'                               e2 → e2'
 -------------------------------        -------------------------------
 cons e1 e2 → cons e1' e2               cons v1 e2 → cons v1 e2'

 head (cons v1 v2) → v1                 tail (cons v1 v2) → v2
 isnil (nil [T])   → true               isnil (cons v1 v2) → false

 e → e'                                 (o mesmo para tail e isnil)
 ------------------
 head e → head e'
```

`head` e `tail` da lista vazia passam na checagem de tipos, mas geram
**erro de execução** (`Erro de execucao: head de lista vazia`) — assim como em
Haskell, o sistema de tipos não sabe se a lista está vazia.

---

## Exemplos (`exemplos/`)

### Programas que executam

| Arquivo                     | Programa                                                                                       | Resultado |
|-----------------------------|------------------------------------------------------------------------------------------------|-----------|
| `01_aritmetica.txt`         | `let x = 5 in x * 2 + 3`                                                                       | `Num 13` |
| `02_lambda.txt`             | `let dobro = \x : Int -> x * 2 in dobro 21`                                                    | `Num 42` |
| `03_lista_construcao.txt`   | `cons 1 (cons 2 (cons 3 nil [Int]))`                                                           | `Cons (Num 1) (Cons (Num 2) (Cons (Num 3) (Nil TInt)))` |
| `04_head_tail.txt`          | `let l = cons 10 (cons 20 (cons 30 nil [Int])) in head (tail l) + head l`                      | `Num 30` |
| `05_isnil.txt`              | `let vazia = \l : [Int] -> isnil l in if vazia (tail (cons 1 nil [Int])) then 100 else 0`      | `Num 100` |
| `06_funcao_curried.txt`     | `let adiciona = \x : Int -> \l : [Int] -> cons x l in adiciona 1 (adiciona 2 nil [Int])`       | `Cons (Num 1) (Cons (Num 2) (Nil TInt))` |
| `07_lista_bool.txt`         | `let flags = cons true (cons false nil [Bool]) in head flags && !(head (tail flags))`          | `Boolean True` |
| `08_lista_de_funcoes.txt`   | `let fs = cons (\x : Int -> x + 1) (cons (\x : Int -> x * 10) nil [(Int -> Int)]) in (head (tail fs)) ((head fs) 4)` | `Num 50` |

### Programas que falham de propósito

| Arquivo                         | Programa                                                              | Erro |
|---------------------------------|-----------------------------------------------------------------------|------|
| `erro_tipo_cons.txt`            | `cons true (cons 1 nil [Int])`                                        | `Type error: Erro: 'cons' nao pode adicionar um elemento do tipo Bool em uma lista do tipo [Int]` |
| `erro_tipo_head.txt`            | `head 5 + 1`                                                          | `Type error: Erro: 'head' espera uma lista. Recebido: Int` |
| `erro_tipo_argumento.txt`       | `let soma = \l : [Int] -> head l + 1 in soma (cons true nil [Bool])`  | `Type error: Erro: tipo de argumento incorreto. Esperado: [Int] Recebido: [Bool]` |
| `erro_execucao_head_vazia.txt`  | `head (tail (cons 1 nil [Int]))`                                      | `Erro de execucao: head de lista vazia` (passa na checagem de tipos, falha ao executar) |

---

## Relação com os critérios de avaliação

- [x] Lexer e parser adaptados com Happy (`Lexer.hs`, `Parser.y`)
- [x] AST com as novas construções (`Nil`, `Cons`, `Head`, `Tail`, `IsNil`, `TList`)
- [x] Interpreter e TypeChecker adaptados (`Interpreter.hs`, `TypeChecker.hs`)
- [x] Exemplos de programas (`exemplos/`)
- [ ] Vídeo de até 5 minutos (entrega até 09/12/2026, 23:59)
