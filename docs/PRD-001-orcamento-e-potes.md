# PRD 001 — Orçamento e potes

**Objetivo:** mostrar o que está comprometido e quanto ainda pode ser destinado sem confundir a meta de um pote com obrigação de gastar.

**Público:** responsável pelo orçamento doméstico. MVP para uso individual; sem compartilhamento ou conciliação bancária.

| ID | Requisito | Aceite |
|---|---|---|
| ORC-01 | Configurar orçamento por competência e renda disponível prevista | Duas fontes aparecem separadas; recebimentos ainda não confirmados não aumentam o caixa real. |
| ORC-02 | Distribuir 100% entre os seis potes | Necessidades 55%; Poupança de longo prazo, Diversão, Educação e Liberdade financeira 10% cada; Doações 5%. Rejeitar soma inválida. A soma em centavos fecha com a renda. |
| ORC-03 | Uma categoria aponta para um pote | Colégio e integral pertencem a Necessidades; balé fica em Educação. O usuário não escolhe pote ou conta ao lançar. Mudanças de mapeamento valem para novas ocorrências; histórico não muda silenciosamente. |
| ORC-04 | Separar compromisso, realizado e margem | Em um pote com limite de R$ 550, previsão aberta de R$ 100 e gasto realizado de R$ 300, a margem é R$ 150. Se os R$ 300 pagaram um compromisso, ele não continua aberto. |
| ORC-05 | Gerar previsões recorrentes | Regerar o mesmo mês não duplica obrigações; editar regra afeta somente ocorrências futuras ainda abertas, com confirmação. |

**UX:** visão por mês; fixos, metas variáveis e aportes ficam identificados. Margem negativa aparece como excesso, sem realocação automática. Aportes a potes não simulam transferências bancárias.

**Sucesso do piloto:** reproduzir um mês de referência e explicar diferenças entre limite, compromisso e realizado sem cálculo manual.

**Fora do MVP:** sugerir cortes automaticamente, conectar bancos e distribuir sobras sem autorização.

**Casos:** UC-01, UC-02, UC-03 em [Casos de uso](UC-casos-de-uso.md).
