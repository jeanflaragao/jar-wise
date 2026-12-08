# PRD 002 — Fluxo de caixa

**Objetivo:** descobrir se há dinheiro nas datas certas, mesmo quando o orçamento mensal é positivo.

| ID | Requisito | Aceite |
|---|---|---|
| CX-01 | Separar competência e data efetiva | Um salário recebido no fim do mês e destinado ao próximo aparece uma vez no caixa, na data efetiva, e uma vez no orçamento, na sua competência. |
| CX-02 | Registrar saldo inicial agregado e distinguir caixa real de projetado | Caixa real usa apenas movimentos confirmados desde o saldo inicial; projeção soma compromissos e entradas ainda abertos. Se o saldo inicial faltar, exibir “não informado”, nunca assumir zero. |
| CX-03 | Confirmar recebimento ou pagamento vinculado | Registrar valor e data efetivos. Repetir o envio não duplica movimento. Diferença exige escolher entre liquidação com ajuste ou saldo residual. |
| CX-04 | Representar rubricas de folha sem dupla contagem | Com salário líquido registrado, plano, seguro e eventual consignado retido não geram outra saída. Reembolso é uma entrada separada, prevista ou confirmada conforme seu estado. |
| CX-05 | Mostrar compromissos até a próxima receita | Na ausência de entrada futura prevista, exibir o horizonte escolhido. Entradas não confirmadas são identificadas como estimativas, não como disponibilidade. |

**UX:** tela Meu mês com saldo real, menor saldo diário projetado e vencimentos. Se entradas e saídas caem no mesmo dia sem horário, não presumir que a entrada estará disponível primeiro; indicar coincidência.

**Sucesso do piloto:** fechar o mês conciliando o saldo informado com os movimentos cadastrados e detectar falta de caixa antes da próxima entrada.

**Casos:** UC-04, UC-05, UC-06 em [Casos de uso](UC-casos-de-uso.md).
