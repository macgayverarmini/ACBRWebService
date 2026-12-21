# Defeitos do ACBr com contorno neste repositório

## ACBrCargaBal: sequência do SETORTXT.TXT (Filizola) sai multiplicada por 100 no FPC 64 bits

Relato e patch para o Projeto ACBr. Revisão observada: SVN r49443 (`Fontes/ACBrDiversos/ACBrCargaBal.pas`,
última alteração em 2025-11-14).

### Sintoma

No modelo `modFilizola`, cada linha do `SETORTXT.TXT` tem 25 posições:

| Posições | Conteúdo | Origem em `PreencherFilizola` |
|---|---|---|
| 1–12 | descrição do setor | `RFill(Produtos[i].Setor.Descricao, 12)` |
| 13–18 | código do produto | `LFIll(Produtos[i].Codigo, 6)` |
| 19–22 | sequência do produto na carga | `LFIll(i + 1, 4)` |
| 23–25 | tecla | `LFill(Produtos[i].Teclado.Tecla, 3)` |

Compilado com Delphi, o primeiro produto sai `ACOUGUE     0001010001001`. Compilado com Free Pascal x86_64
(win64 e linux), sai `ACOUGUE     0001010100001`: a sequência 1 vira `0100`, a 2 vira `0200`, e assim por diante.

### Causa

`TACBrCargaBal` tem estas sobrecargas de `LFIll`:

```pascal
function LFIll(const Str: string; Tamanho: Integer = 0; Caracter: Char = '0'): string; overload;
function LFIll(Valor: Currency; Tamanho: Integer; Decimais: Integer = 2; Caracter: Char = '0'): string; overload;
function LFIll(Valor: Integer; Tamanho: Integer; Caracter: Char = '0'): string; overload;
function LFIll(Valor: Boolean; Caracter: Char = '0'): string; overload;
```

No FPC de 64 bits, a expressão `i + 1` (com `i: Integer`) é avaliada no inteiro nativo, Int64. Não há
sobrecarga `Int64`, e o compilador escolhe `LFIll(Valor: Currency; ...; Decimais = 2)`, que multiplica o valor
por 100. No Delphi, `i + 1` continua `Integer` e a chamada vai para `LFIll(Valor: Integer; ...)`.

Programa mínimo, com as mesmas sobrecargas, no FPC 3.3.1 x86_64:

```text
LF(i + 1, 4)           -> sobrecarga Currency -> "0100"
LF(i, 4)               -> sobrecarga Integer  -> "0000"
LF(Integer(i + 1), 4)  -> sobrecarga Integer  -> "0001"
```

### Correção proposta

```diff
--- a/Fontes/ACBrDiversos/ACBrCargaBal.pas
+++ b/Fontes/ACBrDiversos/ACBrCargaBal.pas
@@ -1273,7 +1273,7 @@
     stlSetor.Add(
       RFill(Produtos[i].Setor.Descricao, 12) +
       LFIll(Produtos[i].Codigo, 6) +
-      LFIll(i + 1, 4) +
+      LFIll(Integer(i + 1), 4) +
       LFill(Produtos[i].Teclado.Tecla, 3)
     );
```

O cast não muda nada no Delphi e faz o FPC escolher a mesma sobrecarga. Uma alternativa mais ampla é declarar
`LFIll(Valor: Int64; Tamanho: Integer; Caracter: Char = '0')`, que cobre outras expressões inteiras.

### Outra chamada para conferir

Em `PreencherRamuza`, `LFIll(Produtos[i].Tara.Valor * 100, 5)` passa um `Currency` para a sobrecarga
`Currency` com `Decimais = 2`, que multiplica por 100 de novo (a tara sai ×10000). Isso acontece nos dois
compiladores; vale confirmar com o layout da Ramuza se a intenção era `LFIll(Produtos[i].Tara.Valor, 5)`.

### Contorno neste repositório

Enquanto a correção não chega ao ACBr, `CorrigirSequenciaSetorFilizola` (em `method/method.acbr.diversos.pas`)
reescreve só as posições 19–22 do `SETORTXT.TXT`, e só quando elas contêm exatamente o valor errado. Com o ACBr
corrigido, o campo já vem certo e o contorno não altera nada. Remover o procedimento quando a correção for
publicada; o teste `TestPostCargaBalancaFilizolaSequenciaSetor` continua válido sem ele.
