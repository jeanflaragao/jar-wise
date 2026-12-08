# Plano técnico

## Decisões iniciais

- Rails monolítico, PostgreSQL e Hotwire; interface responsiva em pt-BR. Configurar fuso America/Fortaleza e moeda BRL. Valores em centavos inteiros; percentuais em pontos-base.
- Versionar o mapeamento de categoria para pote ou guardar seu identificador na ocorrência para preservar histórico. Arredondar metas em centavos; distribuir resíduos por maior resto com desempate determinístico.
- Separar obrigações previstas de movimentos de caixa. Vencimento, competência e data efetiva são campos distintos. Rubricas sem impacto independente de caixa não entram na soma dos movimentos.

## Modelo inicial

| Entidade | Campos e restrições principais |
|---|---|
| Household / User | Escopo de titularidade para leitura e escrita; sem convites no MVP. |
| BudgetMonth / PotAllocation | Household + competência únicos; pote e participação por competência. |
| Category / Recurrence | Categoria, pote, tipo, valor, dia, vigência e histórico de alterações. |
| Obligation | Competência, vencimento, valor nominal, pote de referência, estado e origem. Índice único por recorrência e competência ou contrato e sequência. |
| CashMovement / Settlement | Direção, centavos, data efetiva, vínculo com obrigação, chave de idempotência e razão de ajuste. Correções auditáveis. |
| Loan / Installment | Credor, sequência, vínculo à obrigação e forma de liquidação; baixa em folha não exige movimento adicional. |

Confirmar pagamentos em transação com bloqueio da obrigação e unicidade da chave de idempotência no banco. Evitar sobrescrever registros confirmados: usar estorno ou ajuste explícito e recalcular a projeção.

## Backlog de implementação

1. **Bootstrap:** inicializar Rails, PostgreSQL local, CI com testes; criar autenticação e teste de isolamento.
2. **Primeiro corte vertical (UC-01/02/03):** abrir janeiro com dados fictícios, programar colégio e renderizar Necessidades. Testar arredondamento e geração repetida.
3. **Meu mês (UC-04/05):** saldo inicial, entradas, confirmação e calendário; automatizar o cenário de fim de mês do catálogo.
4. **Folha, dívidas e encerramentos (UC-06/07/08):** baixa sem duplicação, antecipações, posição inicial e visão anual.
5. **Piloto:** carga privada de dados da planilha, conferência lado a lado de um mês, teste de backup/restauração e correção das divergências.

**Pronto para o piloto:** critérios dos PRDs cobertos; testes de concorrência e isolamento verdes; sem dados financeiros pessoais no repositório; backup restaurado em ambiente de teste. Decisões abertas: hospedagem, tratamento de atrasos e política de fechamento/reabertura de mês.
