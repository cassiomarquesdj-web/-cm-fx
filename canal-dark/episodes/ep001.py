"""EP001 — Poupança x inflação x CDI, jan/2020 a nov/2026. Todos os números vêm de data/*.json (Banco Central, SGS)."""
import json
from pathlib import Path
D = Path(__file__).resolve().parent.parent/"data"
MES = ["jan","fev","mar","abr","mai","jun","jul","ago","set","out","nov","dez"]
def L(s): return {a["data"][3:]: float(a["valor"]) for a in json.load(open(D/f"m{s}.json"))}
p, c, i = L(195), L(4391), L(433)
ks = sorted(set(p)&set(c)&set(i), key=lambda k:(k[3:], k[:2]))
lab = lambda k: f"{MES[int(k[:2])-1]}/{k[5:]}"
x = ["dez/19"]+[lab(k) for k in ks]
def acc(ser):
    v=[1000.0]
    for k in ks: v.append(v[-1]*(1+ser[k]/100))
    return v
P, C, I = acc(p), acc(c), acc(i)
Pf, Cf, If = round(P[-1]), round(C[-1]), round(I[-1])
Cir = round(1000+0.85*(C[-1]-1000))
abaixo = sum(1 for a,b in zip(P[1:], I[1:]) if a < b); N = len(ks)
w = min(range(1, len(P)), key=lambda j: P[j]-I[j]); wk = x[w]; Pw, Iw = round(P[w]), round(I[w])
# anual
anos = sorted({k[3:] for k in ks}); ann = {}
for a in anos:
    pr=cr=ir=1
    for k in ks:
        if k[3:]==a: pr*=1+p[k]/100; cr*=1+c[k]/100; ir*=1+i[k]/100
    ann[a]=(round((pr-1)*100,1),round((cr-1)*100,1),round((ir-1)*100,1))
# selic mensal
sel = json.load(open(D/"s432.json")); sm = {}
for a in sel: sm[a["data"][3:]] = float(a["valor"])
sy = [sm[k] for k in ks]; sx = [lab(k) for k in ks]
def idx(label): return sx.index(label)
r = lambda v: f"{v:.1f}".replace(".", ",")
SEL = sy[-1]; SELtxt = str(SEL).replace(".", ",")
d10 = (Cf-Pf)*10
GREENS = "#2ECC71"; AMBER="#F5B041"; RED="#FF5A4F"; FG="#F2F4F7"
FIM = "Conteúdo educativo, não é recomendação de investimento."

long_scenes = [
 dict(chapter="Gancho", say=f"Você deixou mil reais na poupança em janeiro de 2020. Hoje, quase sete anos depois, eles viraram {Pf:,}".replace(",", ".")+f" reais. Parece bom, né? Só que eu fiz a conta com os dados oficiais do Banco Central, e o resultado me incomodou. Porque esse dinheiro passou a maior parte do tempo perdendo para a inflação.",
      draw=dict(kind="bignum", title="Poupança · jan/2020 a nov/2026", **{"from":1000,"to":Pf}, sub="R$ 1.000 deixados na poupança", sub2="valores nominais, sem descontar inflação", color=AMBER), anim=3.5),
 dict(say="Neste vídeo eu vou te mostrar três números. O que a poupança entregou. O que a inflação cobrou. E quanto esses mesmos mil reais teriam virado em um lugar que quase ninguém olha com atenção. O terceiro número é o que mais pesa. Então fica até o fim.",
      draw=dict(kind="cards", title="Três números", cards=[("POUPANÇA", f"R$ {Pf:,}".replace(",","."), AMBER),("INFLAÇÃO (IPCA)", f"R$ {If:,}".replace(",","."), RED),("O TERCEIRO NÚMERO","???", GREENS)]), anim=6),
 dict(chapter="O gráfico", say=f"Olha o gráfico. A linha âmbar é a poupança. A vermelha é a inflação, o IPCA: quanto você precisaria ter hoje para comprar o mesmo que comprava em 2020. E a verde é o CDI, a taxa que serve de referência para a renda fixa. Repara numa coisa: a poupança ficou abaixo da inflação em {abaixo} dos {N} meses. São quase cinco anos com o seu dinheiro valendo menos do que no começo, mesmo com o saldo do extrato subindo.",
      draw=dict(kind="lines", title="R$ 1.000 desde jan/2020", x=x, series=[("CDI",C,GREENS,"-"),("Poupança",P,AMBER,"-"),("Inflação",I,RED,"--")]), anim=9),
 dict(chapter="O pior momento", say=f"O fundo do poço foi {['janeiro','fevereiro','março','abril','maio','junho','julho','agosto','setembro','outubro','novembro','dezembro'][MES.index(wk[:3])]} de 20{wk[-2:]}. Sua poupança valia {Pw:,} reais. Mas, para manter o poder de compra, você precisaria de {Iw:,}. Ou seja, {Iw-Pw} reais sumiram, e o seu extrato continuava mostrando saldo positivo. É assim que a inflação trabalha: em silêncio.".replace(",", "."),
      draw=dict(kind="cards", title=f"O pior ponto · {wk}", cards=[("POUPANÇA", f"R$ {Pw:,}".replace(",","."), AMBER),("PRECISARIA TER", f"R$ {Iw:,}".replace(",","."), RED),("PERDA REAL", f"-R$ {Iw-Pw}", RED)]), anim=5),
 dict(chapter="Por que isso acontece", say=f"Por que isso acontece? A regra da poupança é simples. Quando a Selic está acima de 8,5% ao ano, ela paga 0,5% ao mês mais a TR. O rendimento é travado, não importa o quanto o juro do país suba. Já a Selic, hoje em {SELtxt}% ao ano, é o chão da renda fixa. Em 2020 ela chegou a 2%. Em 2025, a 15%. Quem deixou o dinheiro na poupança nessa subida abriu mão de boa parte dela.",
      draw=dict(kind="steps", title="Taxa Selic (meta)", x=sx, y=sy, notes=[(idx("ago/20"),"2%",AMBER),(idx("ago/22"),"13,75%",FG),(idx("jun/25"),"15%",RED),(len(sy)-1,f"{SELtxt}%",GREENS)]), anim=8),
 dict(chapter="Ano a ano", say=f"Agora, ano a ano. Em 2021, a inflação foi de {r(ann['2021'][2])}%, e a poupança rendeu só {r(ann['2021'][0])}%. Foi aí que o estrago aconteceu. De 2022 em diante ela voltou a ganhar da inflação, só que o CDI rendeu mais de 50% acima dela em todos esses anos. É uma diferença que parece pequena num ano, e enorme em sete.",
      draw=dict(kind="group", title="Rendimento por ano (%)", years=anos, ann=ann), anim=6),
 dict(chapter="O terceiro número", say=f"E aqui está o terceiro número. Mil reais acompanhando o CDI desde janeiro de 2020 teriam virado {Cf:,} reais. São {Cf-Pf} reais a mais que a poupança. Isso é antes do imposto. Descontando 15% de imposto de renda sobre o lucro, que é a alíquota para prazos acima de dois anos, ficariam {Cir:,} reais. Ainda {Cir-Pf} reais acima.".replace(",", "."),
      draw=dict(kind="bars", title="Onde os R$ 1.000 chegaram", base=1000, bars=[("Inflação", If, RED),("Poupança", Pf, AMBER),("CDI com IR", Cir, GREENS),("CDI bruto", Cf, GREENS)]), anim=5),
 dict(chapter="Quanto custa o erro", say=f"Agora multiplica. Se em vez de mil reais fossem dez mil, a diferença bruta entre a poupança e o CDI seria de {d10:,} reais. É dinheiro de verdade que ficou pelo caminho, só porque ninguém olhou para onde ele estava.".replace(",", "."),
      draw=dict(kind="bignum", title="Se fossem R$ 10.000", **{"from":0,"to":d10}, sub="diferença bruta, poupança x CDI, desde jan/2020", color=GREENS), anim=3),
 dict(chapter="O que fazer", say="Então, o que fazer com isso? Primeiro: olhe a sua reserva de emergência e pergunte onde ela está. Ela rende pelo menos o CDI? Tem liquidez diária? É título público ou tem a proteção do FGC? Segundo: sempre desconte a inflação. Rendimento menos inflação é o ganho de verdade. Terceiro: olhe o valor líquido, depois do imposto e das taxas. É isso que fica no seu bolso.",
      draw=dict(kind="list", title="3 perguntas antes de deixar dinheiro parado", items=[("Quanto rende frente ao CDI?","Compare o percentual do CDI, não só o nome do produto"),("Quanto sobra depois da inflação?","Rendimento menos IPCA é o ganho real"),("Quanto fica líquido?","Desconte imposto de renda e taxas")]), anim=8),
 dict(chapter="Fechamento", say="E agora me conta nos comentários: onde está a sua reserva hoje? Poupança, Tesouro, CDB, ou você nem sabia? Se esse vídeo abriu seus olhos, manda para aquela pessoa que ainda deixa o salário parado na poupança. No próximo vídeo, eu vou fazer a conta do juro do cartão de crédito, e te garanto que vai doer mais. Conteúdo educativo, não é recomendação de investimento.",
      draw=dict(kind="text", title="Próximo vídeo", big="Quanto R$ 1.000\nviram no rotativo\ndo cartão?", sub=FIM), anim=3),
]
short1 = [
 dict(say=f"Mil reais na poupança desde 2020 viraram {Pf:,} reais. Parece bom? A inflação diz que não.".replace(",", "."), draw=dict(kind="bignum", title="Poupança desde 2020", **{"from":1000,"to":Pf}, sub="R$ 1.000 deixados na poupança", color=AMBER), anim=2.5),
 dict(say=f"Para manter o poder de compra, você precisaria de {If:,} reais. E o mesmo dinheiro no CDI, antes do imposto, teria virado {Cf:,}. A poupança ficou abaixo da inflação em {abaixo} de {N} meses.".replace(",", "."),
      draw=dict(kind="cards", title="Os 3 números", cards=[("POUPANÇA", f"R$ {Pf:,}".replace(",","."), AMBER),("INFLAÇÃO", f"R$ {If:,}".replace(",","."), RED),("CDI (bruto)", f"R$ {Cf:,}".replace(",","."), GREENS)]), anim=5),
 dict(say="A conta completa, com gráfico, está no vídeo do canal. E você, onde deixa a sua reserva? Conta aqui nos comentários.", draw=dict(kind="text", title="Conta completa no canal", big="Onde está\nsua reserva?", sub=FIM), anim=2),
]
short2 = [
 dict(say="A Selic manda no seu dinheiro, e quase ninguém sabe disso.", draw=dict(kind="text", title="Em 30 segundos", big="A taxa que\nmanda no\nseu dinheiro", sub="Selic"), anim=2),
 dict(say=f"Quando ela sobe, o crédito fica mais caro e a renda fixa paga mais. Em 2020 era 2%. Em 2025 chegou a 15%. Hoje está em {SELtxt}%.",
      draw=dict(kind="steps", title="Taxa Selic (meta)", x=sx, y=sy, notes=[(idx("ago/20"),"2%",AMBER),(idx("jun/25"),"15%",RED),(len(sy)-1,f"{SELtxt}%",GREENS)]), anim=6),
 dict(say="Se você tem dívida, ela pesa. Se tem reserva bem escolhida, ela trabalha para você. Qual dos dois é você? Responde aqui nos comentários.", draw=dict(kind="text", title="E você?", big="Dívida\nou reserva?", sub=FIM), anim=2),
]
FORMATS = {
 "long":   dict(size=(1920,1080), scenes=long_scenes, rate="-3%", pitch="-2Hz", capwords=5),
 "short1": dict(size=(1080,1920), scenes=short1, rate="+3%", pitch="-2Hz", capwords=3, upper=True),
 "short2": dict(size=(1080,1920), scenes=short2, rate="+3%", pitch="-2Hz", capwords=3, upper=True),
}
if __name__ == "__main__":
    print(Pf, If, Cf, Cir, abaixo, N, wk, Pw, Iw, d10, ann, SEL)
