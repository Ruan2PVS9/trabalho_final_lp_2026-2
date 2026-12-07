# Roteiro do vídeo — Listas no Interpretador do Lambda Cálculo

**Duração máxima:** 5:00 (o roteiro fecha em ~4:45 para sobrar margem na edição)
**Pessoa A:** Lexer/Parser + Interpreter (~2:00)
**Pessoa B:** Introdução, TypeChecker, Exemplos e encerramento (~2:45) + edição final

O vídeo segue o caminho de um programa dentro do interpretador:
**texto → tokens → AST → checagem de tipos → avaliação**. Cada pessoa apresenta
a parte que implementou.

| # | Slide                         | Quem | Tempo        | Critério do PDF                         |
|---|-------------------------------|------|--------------|-----------------------------------------|
| 1 | Capa + funcionalidade         | B    | 0:00 – 0:20  | Apresentação                            |
| 2 | Por que listas?               | B    | 0:20 – 0:45  | Justificativa (1,0)                     |
| 3 | Análise léxica                | A    | 0:45 – 1:10  | Lexer (2,0) + explicação das etapas     |
| 4 | Análise sintática (Happy) + AST | A  | 1:10 – 1:50  | Parser (2,0) + AST (1,0)                |
| 5 | TypeChecker                   | B    | 1:50 – 2:50  | TypeChecker (parte dos 3,0)             |
| 6 | Interpreter                   | A    | 2:50 – 3:50  | Interpreter (parte dos 3,0)             |
| 7 | Demonstração (tela do terminal) | B  | 3:50 – 4:35  | Exemplos (1,0)                          |
| 8 | Encerramento                  | A+B  | 4:35 – 4:45  | —                                       |

> Ritmo de referência: ~140 palavras por minuto. As falas abaixo já estão no
> tamanho certo; se passar do tempo, corte exemplos, não explicações.

---

## Slide 1 — Capa (B, 0:00 – 0:20)

**No slide**
- Título: *Listas no Interpretador do Lambda Cálculo Tipado*
- Nomes: Carlos Eduardo Thomas e Ruan Pablo Vitkoski de Souza; disciplina (Linguagens de Programação — UFFS, 2026-2), professor
- Um exemplo grande no centro: `cons 1 (cons 2 (cons 3 nil [Int]))`

**Fala (B)**
> Olá! Nós somos Carlos Eduardo Thomas e Ruan Pablo Vitkoski de Souza, e neste trabalho adicionamos **listas** ao
> interpretador do lambda cálculo tipado que construímos em aula. A lista
> `[1, 2, 3]`, por exemplo, é escrita assim na nossa linguagem: cons 1, cons 2,
> cons 3, nil de Int.

---

## Slide 2 — Por que listas? (B, 0:20 – 0:45)

**No slide**
- Estrutura básica de Haskell, OCaml e Lisp
- Primeira estrutura **recursiva** da linguagem: `nil` ou `cons cabeça cauda`
- Novo **tipo**: `[T]` — listas homogêneas
- Tabela de operações:

| Operação      | Tipo                     |
|---------------|--------------------------|
| `nil [T]`     | `[T]`                    |
| `cons e1 e2`  | `T → [T] → [T]`          |
| `head e`      | `[T] → T`                |
| `tail e`      | `[T] → [T]`              |
| `isnil e`     | `[T] → Bool`             |

**Fala (B)**
> Escolhemos listas porque são a estrutura de dados mais usada nas linguagens
> funcionais, como Haskell e OCaml. Além disso, é a primeira estrutura recursiva
> da linguagem: uma lista ou é vazia, o nil, ou é um elemento na frente de outra
> lista, o cons. E ela exige um tipo novo, a lista de T, o que mostra o sistema de
> tipos crescendo junto com a linguagem. Temos cinco operações: nil, cons, head,
> tail e isnil.

---

## Slide 3 — Análise léxica (A, 0:45 – 1:10)

**No slide**
- Arquivo: `Lexer.hs`
- Novos tokens: `TokNil`, `TokCons`, `TokHead`, `TokTail`, `TokIsNil`, `TokOpenBr`, `TokCloseBr`
- Trecho de código:

```haskell
lexer ('[':cs) = TokOpenBr : lexer cs
lexer (']':cs) = TokCloseBr : lexer cs
...
  ("nil", rest)   -> TokNil   : lexer rest
  ("cons", rest)  -> TokCons  : lexer rest
```

- Pequeno diagrama: `cons 1 nil [Int]` → `[TokCons, TokNum 1, TokNil, TokOpenBr, TokTInt, TokCloseBr]`

**Fala (A)**
> A primeira etapa é a análise léxica, no Lexer.hs. Adicionamos as palavras
> reservadas nil, cons, head, tail e isnil, e os colchetes, que aparecem no tipo
> lista e na lista vazia. A função lexKW lê uma palavra inteira e decide se ela é
> palavra reservada ou nome de variável. Então "cons 1 nil de Int" vira essa
> sequência de tokens.

---

## Slide 4 — Análise sintática (Happy) e AST (A, 1:10 – 1:50)

**No slide**
- Arquivo: `Parser.y`
- Gramática em 3 camadas: `Exp` (operadores, lambda, let, if) → `App` (aplicação e operações de lista) → `Atom`
- Trecho:

```
App  : cons Atom Atom      { Cons $2 $3 }
     | head Atom           { Head $2 }
     ...
Atom : nil '[' Type ']'    { Nil $3 }
Type : '[' Type ']'        { TList $2 }
```

- Precedência: `%nonassoc in else '->'` → **0 conflitos shift/reduce**
- AST (lado direito do slide):

```haskell
| Nil Ty | Cons Expr Expr | Head Expr | Tail Expr | IsNil Expr
data Ty = TInt | TBool | TFun Ty Ty | TList Ty
```

**Fala (A)**
> Na análise sintática usamos o Happy. Dividimos a gramática em três camadas: as
> operações de lista ficam na camada de aplicação, com argumentos atômicos, então
> para passar uma expressão maior é preciso usar parênteses. A lista vazia leva o
> tipo dos elementos entre colchetes, e o tipo lista é uma regra nova em Type.
> Para resolver os conflitos shift/reduce, declaramos in, else e a seta com a
> menor precedência: o corpo de um let, if ou lambda vai o mais longe possível à
> direita. Com isso o Happy gera o parser sem nenhum conflito. Na AST, criamos um
> construtor para cada operação e o tipo TList.

---

## Slide 5 — TypeChecker (B, 1:50 – 2:50)

**No slide**
- Arquivo: `TypeChecker.hs`
- Regras de tipo (notação de dedução):

```
                           Γ ⊢ e1 : T    Γ ⊢ e2 : [T]
 ------------------        --------------------------
 Γ ⊢ nil [T] : [T]           Γ ⊢ cons e1 e2 : [T]

   Γ ⊢ e : [T]              Γ ⊢ e : [T]              Γ ⊢ e : [T]
 ---------------          ----------------        ------------------
 Γ ⊢ head e : T           Γ ⊢ tail e : [T]        Γ ⊢ isnil e : Bool
```

- Trecho do `cons`:

```haskell
inferType ctx (Cons e1 e2) = do
    tElem  <- inferType ctx e1
    tLista <- inferType ctx e2
    case tLista of
      TList t | t == tElem -> Right (TList t)
      ...
```

- Exemplos de mensagens de erro:
  - `'cons' nao pode adicionar um elemento do tipo Bool em uma lista do tipo [Int]`
  - `'head' espera uma lista. Recebido: Int`
- Nota no rodapé: também completamos as regras de `-`, `*`, `&&`, `||`, `!`, `<`, `>` e `let`

**Fala (B)**
> Antes de executar, o programa passa pelo TypeChecker. A função inferType
> recebe o contexto, que guarda o tipo de cada variável, e uma expressão, e
> devolve o tipo ou uma mensagem de erro. As regras novas são estas: nil de T tem
> tipo lista de T; cons exige que o elemento tenha o mesmo tipo dos elementos da
> lista; head devolve o tipo do elemento; tail devolve a própria lista; e isnil
> devolve Bool. Head, tail e isnil usam uma função auxiliar, esperaLista, que
> garante que o argumento é mesmo uma lista. As mensagens de erro mostram os
> tipos na mesma sintaxe dos programas, para o usuário entender o que errou.
> Aproveitamos para completar as regras da aula que faltavam, como subtração,
> multiplicação, operadores lógicos e o let.

---

## Slide 6 — Interpreter (A, 2:50 – 3:50)

**No slide**
- Arquivo: `Interpreter.hs` — semântica small-step, call-by-value
- **Valores:** `nil [T]` e `cons v1 v2`

```haskell
isValue (Nil _)     = True
isValue (Cons v vs) = isValue v && isValue vs
```

- **Regras de redução:**

```
head (cons v1 v2) → v1          isnil (nil [T])    → true
tail (cons v1 v2) → v2          isnil (cons v1 v2) → false
head (nil [T])    → erro de execução
```

- **subst:** passa a substituição para dentro de `Cons`, `Head`, `Tail`, `IsNil`
  (e corrigimos o caso de lambdas aninhadas)

**Fala (A)**
> A última etapa é a avaliação, no Interpreter, com semântica small-step e
> chamada por valor. Uma lista é valor quando é nil, ou um cons em que a cabeça e
> a cauda já são valores. Por isso o step avalia primeiro a cabeça e depois a
> cauda. Head de um cons devolve a cabeça, tail devolve a cauda, e isnil compara
> com nil. Na substituição, que é usada pelo let e pela aplicação de função, a
> variável é substituída dentro de cada um dos novos construtores. Um detalhe
> importante: head e tail da lista vazia passam no TypeChecker, porque o tipo não
> diz se a lista está vazia, então eles geram um erro de execução, igual
> acontece em Haskell.

---

## Slide 7 — Demonstração (B, 3:50 – 4:35)

**Na tela:** terminal (não precisa de slide; se quiser, um slide-título "Demonstração").
Deixar os comandos prontos e gravar em takes separados para cortar na edição.

**Comandos**

```powershell
.\build\lambda.exe < exemplos\04_head_tail.txt        # Num 30
.\build\lambda.exe < exemplos\08_lista_de_funcoes.txt # Num 50
.\build\lambda.exe < exemplos\erro_tipo_cons.txt      # Type error
.\build\lambda.exe < exemplos\erro_execucao_head_vazia.txt
```

(Para compilar antes: `happy Parser.y` e `ghc -outputdir build Main.hs -o build\lambda.exe`.)

Opcional, se sobrar tempo: mostrar a avaliação passo a passo no ghci:

```
ghci Main.hs
> :m + Lexer Parser TypeChecker Interpreter
> mapM_ print . execute . typecheck . parser . lexer $ "head (tail (cons 1 (cons 2 nil [Int])))"
```

**Fala (B)**
> Agora alguns programas em funcionamento. Aqui criamos a lista 10, 20, 30 e
> somamos o segundo elemento com o primeiro: o resultado é 30. Neste outro,
> guardamos duas funções numa lista, somar um e multiplicar por dez, e aplicamos
> as duas sobre o 4: resultado 50. Agora um erro proposital: tentar colocar
> true numa lista de inteiros, e o TypeChecker barra antes de executar. Por fim,
> head da lista vazia: passa na checagem de tipos, mas dá erro na execução.

---

## Slide 8 — Encerramento (A + B, 4:35 – 4:45)

**No slide**
- Resumo do caminho: `texto → Lexer → Parser (Happy) → TypeChecker → Interpreter`
- Lista dos arquivos e da pasta `exemplos/`
- "Obrigado!"

**Fala**
> **A:** Então, as listas passaram por todas as etapas: léxica, sintática e semântica.
> **B:** O código e os exemplos estão no repositório, com o README explicando como executar. Obrigado!

---

## Checklist de gravação e edição (B)

- [ ] Compilar antes de gravar e testar os 4 comandos da demonstração
- [ ] Aumentar a fonte do terminal e do editor (≥ 18 pt) para ficar legível no vídeo
- [ ] Gravar cada slide em um take separado (facilita cortar sem regravar tudo)
- [ ] Conferir na edição que o vídeo final tem **no máximo 5:00**
- [ ] Conferir que a justificativa (slide 2) e as três etapas — léxica, sintática e semântica — aparecem claramente: são 3,0 pontos da nota
- [ ] Enviar código + vídeo até **09/12/2026, 23:59**
