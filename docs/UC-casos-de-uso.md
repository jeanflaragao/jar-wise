# Catálogo de casos de uso

**Ator primário:** titular do orçamento. **Pré-condição comum:** autenticado e autorizado no orçamento doméstico. Identificadores estáveis para issues e testes.

| ID / objetivo | Gatilho e fluxo principal | Alternativas / exceções | Pós-condição verificável |
|---|---|---|---|
| UC-01 · Abrir mês (ORC-01/02) | Selecionar competência, revisar rendas previstas e percentuais, confirmar abertura. | Percentuais inválidos: rejeitar. Mês existente: abrir sem duplicar. | Uma competência por orçamento; alocações fecham em centavos. |
| UC-02 · Programar conta recorrente (ORC-03/05) | Selecionar categoria, valor, dia e vigência; pré-visualizar; confirmar geração. | Dia inexistente: usar último dia do mês. Alteração de valor pede data de vigência. | Uma ocorrência por recorrência e competência; pote herdado da categoria. |
| UC-03 · Consultar pote (ORC-04) | Escolher o mês e abrir um pote para ver itens abertos, realizados e margem. | Sem renda prevista: destacar base indisponível; excesso: sinalizar sem remanejar. | Totais explicáveis pelos itens exibidos. |
| UC-04 · Confirmar receita (CX-01/03) | Abrir entrada prevista; informar valor, data efetiva e competência; confirmar. | Receita extra: criar movimento avulso. Reenvio: retornar a confirmação existente. | Um único crédito real; previsão correspondente deixa de ser aberta se liquidada. |
| UC-05 · Registrar pagamento (CX-02/03/05) | Selecionar compromisso; informar data e valor; confirmar e rever caixa até próxima entrada. | Valor diferente: liquidação com ajuste ou pagamento parcial. Sem saldo inicial: não calcular disponibilidade. | Saldo aberto atualizado e apenas um movimento por confirmação. |
| UC-06 · Lançar folha e ressarcimento (CX-04/DIV-05) | Registrar salário líquido; vincular rubricas e parcela, se houver; confirmar o ressarcimento separadamente quando recebido. | Sem crédito confirmado: ressarcimento continua previsto. Rubrica transitória: não amortizar parcela já quitada. | Caixa reflete líquido e eventual crédito; não há saída ou amortização duplicada. |
| UC-07 · Antecipar parcela (DIV-01/02/03) | Selecionar parcela aberta; informar pagamento efetivo; confirmar e revisar diferença nominal. | Parcela já quitada: bloquear segunda baixa. Quitada antes da abertura: importar como posição inicial, sem movimento de caixa. | Parcela sai dos pendentes e conserva vencimento original. |
| UC-08 · Consultar encerramentos (DIV-04) | Escolher horizonte; visualizar parcelas mensais e último vencimento por contrato. | Contrato com saldo aberto vencido: sinalizar, não declarar quitado. | Projeção deixa de incluir parcelas quitadas; total nominal é rastreável. |

## Cenário de ponta a ponta

Com dados fictícios: salário de R$ 2.000 recebido em 31/12, destinado a janeiro; escola de R$ 1.200 no dia 1; outra entrada prevista de R$ 1.000 dia 15; carro de R$ 900 dia 15. Com saldo inicial zero antes do salário, o saldo efetivo após a escola é R$ 800. Antes de confirmar a receita do dia 15, o app não pode tratar os R$ 1.000 como disponíveis; a projeção diária pode indicar R$ 900 no fechamento do dia 15, com aviso de coincidência de horários.
