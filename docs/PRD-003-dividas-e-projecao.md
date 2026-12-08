# PRD 003 — Dívidas e projeção anual

**Objetivo:** enxergar quanto falta, o mês de encerramento e o efeito dos contratos no caixa.

| ID | Requisito | Aceite |
|---|---|---|
| DIV-01 | Cadastrar contrato ativo e parcelas restantes | Exibir credor, sequência, vencimento, valor nominal e saldo nominal aberto. Saldo nominal não é cotação de quitação. |
| DIV-02 | Registrar antecipação efetiva | Uma parcela nominal de R$ 500 quitada antes por R$ 480 registra saída de R$ 480 no dia efetivo, diferença de R$ 20 e nenhum débito futuro para aquela parcela. |
| DIV-03 | Importar posição de abertura | Parcela quitada antes do início do controle pode entrar como histórico de abertura sem gerar saída no período nem ficar pendente. |
| DIV-04 | Consolidar mês a mês | Depois da última parcela em abril, maio não contém nova cobrança. Encerramento previsto não significa contrato quitado enquanto houver parcelas abertas. |
| DIV-05 | Baixar parcela descontada em folha | A dívida amortiza sem duplicar a saída já refletida no salário líquido. Se houver desconto transitório seguido de ressarcimento, manter os dois eventos de caixa distintos sem amortizar a mesma parcela novamente. |

**Fora do MVP:** cálculo de juros bancários, consulta a credores e recomendação automática de quitação. Simulação isolada é evolução pós-piloto e não altera registros reais.

**Casos:** UC-06, UC-07, UC-08 em [Casos de uso](UC-casos-de-uso.md).
