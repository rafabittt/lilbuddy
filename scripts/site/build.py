#!/usr/bin/env python3
"""Builds the LilBuddy website into docs/ (served by GitHub Pages from main /docs).

    python3 scripts/site/build.py

Writes docs/index.html (English), docs/pt/index.html (Brazilian Portuguese),
docs/assets/site.css, sitemap.xml and robots.txt. docs/assets/site.js reads the
latest release from the GitHub API. The version comes from version.env; the DMG
size from dist/<version>/LilBuddy.dmg when it exists. The pets are drawn as SVG
straight from Sources/LilBuddy/Mascots.swift, so the site always matches the app.
No dependencies.
"""
import hashlib
import html
import json
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "docs")
SITE = "https://rafabitt.com.br/lilbuddy/"
REPO = "https://github.com/rafabittt/lilbuddy"
DEV = "https://github.com/rafabittt"
DOWNLOAD = REPO + "/releases/latest/download/LilBuddy.dmg"
ALL_APPS = "https://rafabitt.com.br/"
LASTMOD = "2026-12-25"  # update when the page text changes
ALTS = (f'<xhtml:link rel="alternate" hreflang="en" href="{SITE}"/>'
        f'<xhtml:link rel="alternate" hreflang="pt-BR" href="{SITE}pt/"/>'
        f'<xhtml:link rel="alternate" hreflang="x-default" href="{SITE}"/>')

VERSION = re.search(r'^VERSION=(\S+)', open(os.path.join(ROOT, "version.env")).read(), re.M).group(1)
_dmg = os.path.join(ROOT, "dist", VERSION, "LilBuddy.dmg")
SIZE_MB = os.path.getsize(_dmg) / 1e6 if os.path.exists(_dmg) else 1.8  # fallback: LilBuddy.dmg of the latest release


# ---------------------------------------------------------------- pets from the app

def _load_mascots():
    src = open(os.path.join(ROOT, "Sources", "LilBuddy", "Mascots.swift")).read()
    ink = re.search(r'let ink = rgb\(([^)]*)\)', src).group(1)
    legs = {k: re.findall(r'"([^"]+)"', v) for k, v in
            re.findall(r'static let (legs\w+) = \[([^\]]*)\]', src)}
    pets = []
    for name, body in re.findall(r'static let (\w+) = Mascot\((.*?)\n    \)', src, re.S):
        pid = re.search(r'id: "([^"]+)"', body).group(1)
        title = re.search(r'name: "([^"]+)"', body).group(1)
        pal_src = re.search(r'palette: \[(.*?)\],\n', body, re.S).group(1)
        palette = {}
        for key, val in re.findall(r'"(\w)": (ink|rgb\([^)]*\))', pal_src):
            nums = ink if val == "ink" else val[4:-1]
            r, g, b = (round(float(x) * 255) for x in nums.split(","))
            palette[key] = f"#{r:02x}{g:02x}{b:02x}"
        head = re.findall(r'"([.A-Z]{11})"', re.search(r'head: \[(.*?)\]', body, re.S).group(1))
        pets.append(dict(id=pid, name=title, palette=palette, head=head))
    return pets, legs


PETS, LEGS = _load_mascots()
CYCLE = ["legsStepLeft", "legsTogether", "legsStepRight", "legsTogether"]


def pet_rects(pet, legs):
    """Pixel rows -> <rect>s, merging runs of the same color on a row."""
    out = []
    for y, row in enumerate(pet["head"] + LEGS[legs]):
        x = 0
        while x < len(row):
            ch = row[x]
            if ch not in pet["palette"]:
                x += 1
                continue
            run = 1
            while x + run < len(row) and row[x + run] == ch:
                run += 1
            out.append(f'<rect x="{x}" y="{y}" width="{run}" height="1" fill="{pet["palette"][ch]}"/>')
            x += run
    return "".join(out)


def pet_svg(pet, cls, label="", walking=False):
    aria = f'role="img" aria-label="{html.escape(label)}"' if label else 'aria-hidden="true" focusable="false"'
    if walking:
        frames = "".join(f'<g class="f f{i}">{pet_rects(pet, legs)}</g>' for i, legs in enumerate(CYCLE))
    else:
        frames = pet_rects(pet, "legsTogether")
    return f'<svg class="{cls}" viewBox="0 0 11 12" shape-rendering="crispEdges" {aria}>{frames}</svg>'


# ---------------------------------------------------------------- text

def size_text(lang):
    if SIZE_MB is None:
        return ""
    n = f"{SIZE_MB:.1f}"
    return (n.replace(".", ",") if lang == "pt-BR" else n) + " MB"


EN = dict(
    lang="en", path="", other="pt/", other_label="Português", other_hreflang="pt-BR", og_locale="en_US", og_image="og.jpg",
    title="LilBuddy: a free pixel desktop pet for your MacBook notch",
    desc="A tiny pixel-art cat, robot or frog that walks around your MacBook's notch. Free, open-source Mac app: no account, no permissions, no tracking.",
    shot_alt="A tiny pixel-art cat walking along the bottom edge of a MacBook notch",
    eyebrow="Free and open source · MacBooks with a notch · macOS 13 or later",
    h1="A tiny pixel pet for your <em>MacBook notch.</em>",
    lead="LilBuddy is a free desktop pet for MacBooks with a notch. A pixel-art cat, robot or frog walks down one side of the notch, across the bottom and up the other, takes a short break and walks back.",
    cta="Download for Mac", cta2="View on GitHub",
    meta="Version <span data-version>{v}</span>{size} · Apple Silicon · Signed and notarized",
    lang_note="The app's interface is in Brazilian Portuguese for now.",
    pets_h="Pick your buddy",
    pets_p="Three pets, chosen in the menu bar menu. The menu bar icon changes to match.",
    pet_desc={"gatinho": "An orange cat", "robozinho": "A blue robot", "sapinho": "A green frog"},
    what_h="What it does",
    what=[("Walks around the notch", "Down the left side, across the bottom, up the right side. Feet always on the edge, head pointing out."),
          ("Never in the way", "Clicks go straight through it, so it never blocks what's under it. No windows, no notifications."),
          ("Takes a break when your Mac is busy", "When the CPU stays at 85% or more, the pet fades out. It comes back when the CPU drops below 80%. You can turn this off."),
          ("Opens when you log in", "It starts with your Mac by itself. One click in the menu turns it off."),
          ("No permissions", "LilBuddy doesn't ask for any permission. No account, no analytics, no telemetry."),
          ("Updates itself", "It checks for new versions by itself, and you can also choose Procurar atualizações… (Check for Updates) in its menu.")],
    install_h="Install LilBuddy on your Mac",
    install=["Download LilBuddy.dmg and open it.", "Drag LilBuddy to the Applications folder.", "Open LilBuddy. Your pet shows up at the notch and its head appears in the menu bar."],
    install_note="LilBuddy is signed with a Developer ID and notarized, so macOS opens it normally.",
    facts_h="At a glance",
    facts=[("What it is", "A desktop pet that walks around the MacBook notch"),
           ("Price", "Free, with no in-app purchases"),
           ("License", "Open source (MIT)"),
           ("Works on", "Macs with Apple Silicon, macOS 13 Ventura or later"),
           ("Permissions", "None"),
           ("Privacy", "No account, no analytics, no telemetry. It only goes online to check for updates."),
           ("App language", "Brazilian Portuguese"),
           ("Where to get it", "A signed and notarized DMG on GitHub")],
    faq_h="Questions",
    faq=[("How do I put a pet on my MacBook's notch?", "Download LilBuddy.dmg, drag LilBuddy to Applications and open it. A pixel-art cat starts walking around the notch right away. To switch to the robot or the frog, click the pet's head in the menu bar and choose Mascote."),
         ("Which Macs does it work on?", "Macs with Apple Silicon on macOS 13 Ventura or later. It's made for MacBooks with a notch, the black cutout at the top of the screen. The notch arrived with the 14-inch and 16-inch MacBook Pro in 2021 and with the MacBook Air with M2 in 2022. The MacBook Air with M1 and the MacBook Neo don't have one."),
         ("Does it work without a notch?", "It should, but that hasn't been tested yet. On a Mac without a notch, LilBuddy draws its path around a virtual notch in the middle of the menu bar."),
         ("Is it really free?", "Yes. No trial, no subscription, no account. The code is on GitHub under the MIT License."),
         ("Does it slow down my Mac or drain the battery?", "It's built to do very little: it only redraws the small area around the pet and stops when the display sleeps. When the CPU stays at 85% or more, the pet fades out until things calm down. Long use on battery hasn't been measured yet, so there's no number to give you."),
         ("Does it cover my menu bar icons?", "The pet stays right at the edge of the notch, so it can pass over an icon that sits next to it. Clicks go straight through the pet, so the icon still works."),
         ("Is it like a Dynamic Island app for the Mac?", "No. Those apps turn the notch into a place for things like music controls. LilBuddy only puts a pet there."),
         ("Can I stop the animation?", "Yes. With Reduce Motion turned on in the Mac's accessibility settings, the pet stands still at the notch."),
         ("Does it send anything anywhere?", "No. The only connection is the update check, which reads the list of versions from GitHub."),
         ("What has been tested?", "On one MacBook Pro with a notch: notch detection, the full walk with all three pets, the pause under heavy CPU load and the login item being registered. Not tested yet: opening after a real restart, clicking every menu item, a second screen, full-screen apps, Macs without a notch, older macOS versions and long use on battery."),
         ("Can I draw my own pet?", "Yes. Every pet is a small grid of letters in the code. CONTRIBUTING.md on GitHub explains how to add one."),
         ("Is the app in English?", "Not yet. The menu is in Brazilian Portuguese for now. This site and the README are in English."),
         ("How do I remove it?", "In the menu, turn off Abrir ao ligar o Mac (Open at login), choose Sair do LilBuddy (Quit), then move the app from Applications to the Trash.")],
    open_h="Free and open source (MIT)",
    open_p="Read the code, report a problem or draw a new pet on GitHub. If LilBuddy makes you smile, a star on GitHub helps more people find it.",
    open_cta="Star on GitHub",
    made='Made by <a href="' + DEV + '">Rafael Bittencourt</a>',
    links=[("More free apps", ALL_APPS), ("GitHub", REPO), ("Releases", REPO + "/releases"), ("Issues", REPO + "/issues"), ("License", REPO + "/blob/main/LICENSE")],
    skip="Skip to content",
)

PT = dict(
    lang="pt-BR", path="pt/", other="", other_label="English", other_hreflang="en", og_locale="pt_BR", og_image="og-pt.jpg",
    title="LilBuddy: bichinho no notch do MacBook, app grátis para Mac",
    desc="Um gatinho, robozinho ou sapinho em pixel art que anda em volta do notch do MacBook. App grátis e open source, sem conta e sem pedir permissões.",
    shot_alt="Um gatinho em pixel art andando pela borda de baixo do notch de um MacBook",
    eyebrow="Grátis e open source · MacBooks com notch · macOS 13 ou superior",
    h1="Um bichinho em pixel art <em>no notch do seu MacBook.</em>",
    lead="O LilBuddy é um desktop pet grátis para MacBooks com notch: um gatinho, robozinho ou sapinho que desce por um lado do notch, cruza por baixo, sobe pelo outro, descansa um pouco e volta.",
    cta="Baixar para Mac", cta2="Ver no GitHub",
    meta="Versão <span data-version>{v}</span>{size} · Apple Silicon · Assinado e notarizado",
    lang_note="",
    pets_h="Escolha seu bichinho",
    pets_p="Três bichinhos, escolhidos no menu da barra de menus. O ícone da barra muda junto.",
    pet_desc={"gatinho": "Um gato laranja", "robozinho": "Um robô azul", "sapinho": "Um sapo verde"},
    what_h="O que ele faz",
    what=[("Anda em volta do notch", "Desce pela esquerda, cruza por baixo, sobe pela direita. Os pés sempre na borda e a cabeça para fora."),
          ("Nunca atrapalha", "O clique atravessa o bichinho, então ele nunca bloqueia o que está embaixo. Sem janelas, sem notificações."),
          ("Dá uma pausa quando o Mac está ocupado", "Quando a CPU fica em 85% ou mais, o bichinho some devagar. Ele volta quando a CPU cai abaixo de 80%. Dá para desligar."),
          ("Abre ao ligar o Mac", "Ele começa junto com o Mac sozinho. Um clique no menu desliga."),
          ("Nenhuma permissão", "O LilBuddy não pede nenhuma permissão. Sem conta, sem estatísticas de uso, sem telemetria."),
          ("Se atualiza sozinho", "Ele procura versões novas sozinho, e você também pode escolher Procurar atualizações… no menu dele.")],
    install_h="Como instalar o LilBuddy no Mac",
    install=["Baixe o LilBuddy.dmg e abra.", "Arraste o LilBuddy para a pasta Aplicativos.", "Abra o LilBuddy. O bichinho aparece no notch e a cabeça dele aparece na barra de menus."],
    install_note="O LilBuddy é assinado com Developer ID e notarizado, então o macOS abre normalmente.",
    facts_h="Resumo",
    facts=[("O que é", "Um desktop pet que anda em volta do notch do MacBook"),
           ("Preço", "Grátis, sem compras dentro do app"),
           ("Licença", "Código aberto (MIT)"),
           ("Funciona em", "Macs com Apple Silicon e macOS 13 Ventura ou superior"),
           ("Permissões", "Nenhuma"),
           ("Privacidade", "Sem conta, sem estatísticas de uso, sem telemetria. Só acessa a internet para procurar atualizações."),
           ("Idioma do app", "Português do Brasil"),
           ("Onde baixar", "DMG assinado e notarizado, no GitHub")],
    faq_h="Perguntas",
    faq=[("Como colocar um bichinho no notch do MacBook?", "Baixe o LilBuddy.dmg, arraste o LilBuddy para Aplicativos e abra. Um gatinho em pixel art começa a andar em volta do notch na hora. Para trocar pelo robozinho ou pelo sapinho, clique na cabeça do bichinho na barra de menus e escolha Mascote."),
         ("Em quais Macs funciona?", "Macs com Apple Silicon no macOS 13 Ventura ou superior. Ele foi feito para MacBooks com notch, o recorte preto no alto da tela. O notch chegou no MacBook Pro de 14 e 16 polegadas em 2021 e no MacBook Air com M2 em 2022. O MacBook Air com M1 e o MacBook Neo não têm."),
         ("Funciona sem notch?", "Deve funcionar, mas isso ainda não foi testado. Num Mac sem notch, o LilBuddy anda em volta de um notch \"virtual\" no meio da barra de menus."),
         ("É grátis mesmo?", "Sim. Sem período de teste, sem assinatura, sem conta. O código está no GitHub com licença MIT."),
         ("Ele deixa o Mac lento ou gasta bateria?", "Ele foi feito para trabalhar o mínimo: só redesenha a pequena área em volta do bichinho e para quando a tela dorme. Quando a CPU fica em 85% ou mais, o bichinho some até as coisas acalmarem. O uso longo na bateria ainda não foi medido, então não há um número para dar."),
         ("Ele cobre os ícones da barra de menus?", "O bichinho fica colado na borda do notch, então pode passar por cima de um ícone que esteja bem ao lado. O clique atravessa o bichinho, e o ícone continua funcionando."),
         ("É um app do tipo Dynamic Island para Mac?", "Não. Esses apps usam o notch para coisas como controlar música. O LilBuddy só coloca um bichinho lá."),
         ("Dá para parar a animação?", "Dá. Com a opção Reduzir Movimento ligada nos ajustes de acessibilidade do Mac, o bichinho fica parado no notch."),
         ("Ele envia alguma coisa para algum lugar?", "Não. A única conexão é a procura de atualizações, que lê a lista de versões no GitHub."),
         ("O que já foi testado?", "Em um MacBook Pro com notch: a detecção do notch, a caminhada completa com os três bichinhos, a pausa com a CPU muito ocupada e o registro para abrir ao ligar. Ainda não testado: abrir depois de reiniciar o Mac de verdade, clicar em cada item do menu, segunda tela, apps em tela cheia, Macs sem notch, versões mais antigas do macOS e uso longo na bateria."),
         ("Posso desenhar meu próprio bichinho?", "Pode. Cada bichinho é uma gradezinha de letras no código. O CONTRIBUTING.md no GitHub explica como acrescentar um."),
         ("Como eu removo?", "No menu, desligue Abrir ao ligar o Mac, escolha Sair do LilBuddy e mova o app de Aplicativos para o Lixo.")],
    open_h="Grátis e open source (MIT)",
    open_p="Leia o código, relate um problema ou desenhe um bichinho novo no GitHub. Se o LilBuddy te fez sorrir, uma estrela no GitHub ajuda mais gente a encontrar o app.",
    open_cta="Dar estrela no GitHub",
    made='Feito por <a href="' + DEV + '">Rafael Bittencourt</a>',
    links=[("Mais apps grátis", ALL_APPS), ("GitHub", REPO), ("Versões", REPO + "/releases"), ("Issues", REPO + "/issues"), ("Licença", REPO + "/blob/main/LICENSE")],
    skip="Pular para o conteúdo",
)

e = html.escape


def asset_v(name):
    with open(os.path.join(OUT, "assets", name), "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()[:10]


def scene(t):
    """Illustration of the top of a MacBook screen: the menu bar, the notch and the cat
    walking upside down along the notch's bottom edge (as in the app). CSS animates it;
    with reduced motion it stands still."""
    cat = PETS[0]
    return (f'    <figure class="scene" role="img" aria-label="{e(t["shot_alt"])}">\n'
            '      <div class="bar"></div>\n'
            '      <div class="notch"><div class="track"><div class="walker">'
            + pet_svg(cat, "pet", walking=True) +
            '</div></div></div>\n'
            '    </figure>')


def page(t):
    R = "../" if t["path"] else ""
    canonical = SITE + t["path"]
    size = size_text(t["lang"])
    meta = t["meta"].format(v=e(VERSION), size=f' · <span data-size>{size}</span>' if size else ' <span data-size hidden></span>')
    app = {
        "@type": "SoftwareApplication", "name": "LilBuddy",
        "softwareVersion": VERSION, "operatingSystem": "macOS 13 or later", "applicationCategory": "DesktopEnhancementApplication",
        "processorRequirements": "Apple Silicon",
        "isAccessibleForFree": True, "license": "https://opensource.org/licenses/MIT",
        "offers": {"@type": "Offer", "price": "0", "priceCurrency": "USD"},
        "description": t["desc"], "url": canonical, "downloadUrl": DOWNLOAD,
        "inLanguage": "pt-BR",  # the language of the app itself, not of the page
        "image": [SITE + "assets/icon-512.png", SITE + "assets/mascots.png"],
        "author": {"@type": "Person", "name": "Rafael Bittencourt", "alternateName": "rafabittt", "url": ALL_APPS, "sameAs": [DEV]},
        "featureList": [h for h, _ in t["what"]], "sameAs": [REPO],
    }
    faq_ld = {"@type": "FAQPage", "inLanguage": t["lang"], "mainEntity": [
        {"@type": "Question", "name": q, "acceptedAnswer": {"@type": "Answer", "text": a}} for q, a in t["faq"]]}
    ld = json.dumps({"@context": "https://schema.org", "@graph": [app, faq_ld]}, ensure_ascii=False)
    pets = "\n".join(
        f'      <li><div class="tile">{pet_svg(p, "pet", walking=True)}</div><h3>{e(p["name"])}</h3><p>{e(t["pet_desc"].get(p["id"], ""))}</p></li>'
        for p in PETS)
    what = "\n".join(f'      <li><h3>{e(h)}</h3><p>{e(p)}</p></li>' for h, p in t["what"])
    install = "\n".join(f"      <li>{e(s)}</li>" for s in t["install"])
    faq = "\n".join(f'      <details><summary>{e(q)}</summary><p>{e(a)}</p></details>' for q, a in t["faq"])
    facts = "\n".join(f'      <div><dt>{e(k)}</dt><dd>{e(v)}</dd></div>' for k, v in t["facts"])
    links = " · ".join(f'<a href="{u}">{e(n)}</a>' for n, u in t["links"])
    lang_note = f'\n    <p class="meta">{e(t["lang_note"])}</p>' if t["lang_note"] else ""
    return f"""<!doctype html>
<html lang="{t['lang']}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="color-scheme" content="light dark">
<meta name="theme-color" content="#f6f1e9" media="(prefers-color-scheme: light)">
<meta name="theme-color" content="#16141a" media="(prefers-color-scheme: dark)">
<title>{e(t['title'])}</title>
<meta name="description" content="{e(t['desc'])}">
<link rel="canonical" href="{canonical}">
<link rel="alternate" hreflang="en" href="{SITE}">
<link rel="alternate" hreflang="pt-BR" href="{SITE}pt/">
<link rel="alternate" hreflang="x-default" href="{SITE}">
<meta property="og:type" content="website">
<meta property="og:site_name" content="LilBuddy">
<meta property="og:title" content="{e(t['title'])}">
<meta property="og:description" content="{e(t['desc'])}">
<meta property="og:url" content="{canonical}">
<meta property="og:image" content="{SITE}assets/{t['og_image']}">
<meta property="og:image:width" content="1200">
<meta property="og:image:height" content="630">
<meta property="og:image:alt" content="{e(t['shot_alt'])}">
<meta property="og:locale" content="{t['og_locale']}">
<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:title" content="{e(t['title'])}">
<meta name="twitter:description" content="{e(t['desc'])}">
<meta name="twitter:image" content="{SITE}assets/{t['og_image']}">
<meta name="twitter:image:alt" content="{e(t['shot_alt'])}">
<link rel="icon" type="image/png" href="{R}assets/favicon.png">
<link rel="apple-touch-icon" href="{R}assets/icon-180.png">
<link rel="stylesheet" href="{R}assets/site.css?v={asset_v('site.css')}">
<script type="application/ld+json">{ld}</script>
</head>
<body>
<a class="skip" href="#main">{e(t['skip'])}</a>
<header class="top">
  <a class="brand" href="{R or './'}"><img src="{R}assets/favicon.png" alt="" width="28" height="28"> LilBuddy</a>
  <nav><a href="{R}{t['other']}" hreflang="{t['other_hreflang']}" lang="{t['other_hreflang']}">{e(t['other_label'])}</a> <a href="{REPO}">GitHub</a></nav>
</header>
<main id="main">
  <section class="hero">
{scene(t)}
    <p class="eyebrow">{e(t['eyebrow'])}</p>
    <h1>{t['h1']}</h1>
    <p class="lead">{e(t['lead'])}</p>
    <p class="ctas"><a class="btn primary" href="{DOWNLOAD}" data-dl>{e(t['cta'])}</a> <a class="btn" href="{REPO}">{e(t['cta2'])}</a></p>
    <p class="meta">{meta}</p>{lang_note}
  </section>

  <section id="pets">
    <h2>{e(t['pets_h'])}</h2>
    <p class="sub">{e(t['pets_p'])}</p>
    <ul class="pets">
{pets}
    </ul>
  </section>

  <section id="what">
    <h2>{e(t['what_h'])}</h2>
    <ul class="grid features">
{what}
    </ul>
  </section>

  <section id="install">
    <h2>{e(t['install_h'])}</h2>
    <ol class="steps">
{install}
    </ol>
    <p class="note">{e(t['install_note'])}</p>
    <p class="ctas"><a class="btn primary" href="{DOWNLOAD}" data-dl>{e(t['cta'])}</a></p>
  </section>

  <section id="facts">
    <h2>{e(t['facts_h'])}</h2>
    <dl class="facts">
{facts}
    </dl>
  </section>

  <section id="faq">
    <h2>{e(t['faq_h'])}</h2>
    <div class="faq">
{faq}
    </div>
  </section>

  <section id="open-source" class="open">
    <h2>{e(t['open_h'])}</h2>
    <p>{e(t['open_p'])}</p>
    <p class="ctas"><a class="btn" href="{REPO}">★ {e(t['open_cta'])}</a></p>
  </section>
</main>
<footer>
  <p>{t['made']} · LilBuddy · by <a href="{DEV}">rafabittt</a></p>
  <p>{links}</p>
</footer>
<script src="{R}assets/site.js?v={asset_v('site.js')}" defer></script>
</body>
</html>
"""


# Warm paper neutrals and the cat's orange as the one accent.
CSS = """:root{--bg:#f6f1e9;--fg:#1d1a22;--muted:#625c69;--card:#fffdf9;--line:#e4dccf;--accent:#ff9e6b;--accent-ink:#a3420f;--on-accent:#2a1205;--ring:#a3420f;--bar:#e9e3d8;--notch:#0a0a0d}
@media (prefers-color-scheme:dark){:root{--bg:#16141a;--fg:#f3eff6;--muted:#a9a2b0;--card:#201d25;--line:#302c36;--accent:#ffa877;--accent-ink:#ffb88f;--on-accent:#2a1205;--ring:#ffb88f;--bar:#2a2730;--notch:#000}}
*{box-sizing:border-box}
html{-webkit-text-size-adjust:100%;scroll-behavior:smooth}
@media (prefers-reduced-motion:reduce){html{scroll-behavior:auto}}
body{margin:0;background:var(--bg);color:var(--fg);font:17px/1.55 -apple-system,BlinkMacSystemFont,"SF Pro Text","Helvetica Neue",Arial,sans-serif;-webkit-font-smoothing:antialiased}
a{color:var(--accent-ink);text-underline-offset:2px}
:focus-visible{outline:3px solid var(--ring);outline-offset:3px;border-radius:6px}
.skip{position:absolute;left:-999px}.skip:focus{left:12px;top:12px;background:var(--card);padding:8px 12px;border-radius:8px;z-index:9}
.top{display:flex;justify-content:space-between;align-items:center;max-width:1080px;margin:0 auto;padding:14px 24px}
.brand{display:flex;gap:10px;align-items:center;font-weight:600;color:var(--fg);text-decoration:none;min-height:44px}
.brand img{border-radius:7px}
.top nav{display:flex;gap:4px}
.top nav a{display:inline-flex;align-items:center;min-height:44px;padding:0 12px;border-radius:999px;color:var(--muted);text-decoration:none;font-size:15px}
.top nav a:hover{color:var(--fg);background:var(--card)}
main{max-width:1080px;margin:0 auto;padding:0 24px}
section{padding:72px 0;border-top:1px solid var(--line)}
section.hero{border-top:0;text-align:center;padding:24px 0 64px}
.eyebrow{display:inline-block;color:var(--muted);font-size:14px;font-weight:500;margin:0 0 14px;padding:5px 12px;border:1px solid var(--line);border-radius:999px;background:var(--card)}
h1{font-size:clamp(36px,6.2vw,62px);line-height:1.05;letter-spacing:-.03em;font-weight:600;margin:0 auto 18px;max-width:800px;text-wrap:balance}
h1 em{font-style:normal;background:linear-gradient(transparent 80%,var(--accent) 80%,var(--accent) 95%,transparent 95%);padding:0 .06em}
.lead{font-size:clamp(18px,2.2vw,21px);color:var(--muted);max-width:660px;margin:0 auto 28px;text-wrap:pretty}
h2{font-size:clamp(26px,3.4vw,34px);line-height:1.15;letter-spacing:-.02em;font-weight:600;margin:0 0 28px}
h3{font-size:17px;font-weight:600;margin:0 0 6px}
.sub{color:var(--muted);margin:-16px 0 28px}
.ctas{display:flex;flex-wrap:wrap;justify-content:center;gap:10px;margin:0 0 14px}
#install .ctas{justify-content:flex-start}
.btn{display:inline-flex;align-items:center;justify-content:center;min-height:48px;padding:0 24px;border-radius:999px;border:1px solid var(--line);background:var(--card);color:var(--fg);text-decoration:none;font-weight:600;transition:transform .15s}
.btn.primary{background:var(--accent);border-color:var(--accent);color:var(--on-accent)}
.btn:hover{transform:translateY(-1px)}
.meta{color:var(--muted);font-size:14px;margin:0 0 4px}
/* The hero scene: menu bar + notch + the cat walking upside down under it. */
.scene{position:relative;max-width:760px;height:150px;margin:0 auto 34px;border-radius:0 0 26px 26px;overflow:hidden;background:linear-gradient(var(--card),var(--bg));box-shadow:0 0 0 1px var(--line)}
.scene .bar{position:absolute;inset:0 0 auto 0;height:34px;background:var(--bar)}
.scene .notch{position:absolute;left:50%;top:0;width:260px;height:40px;margin-left:-130px;background:var(--notch);border-radius:0 0 14px 14px}
.scene .track{position:absolute;left:14px;right:14px;top:100%;height:0}
.scene .walker{position:absolute;left:0;top:0;width:44px;animation:walk 9s linear infinite}
.scene .pet{display:block;width:44px;height:48px;margin-top:-4px;transform:scaleY(-1)}
@keyframes walk{0%,8%{left:0;transform:scaleX(1)}46%{left:calc(100% - 44px);transform:scaleX(1)}46.01%,54%{left:calc(100% - 44px);transform:scaleX(-1)}92%{left:0;transform:scaleX(-1)}92.01%,100%{left:0;transform:scaleX(1)}}
.pet .f{visibility:hidden;animation:frame .6s steps(1) infinite}
.pet .f0{animation-delay:0s}.pet .f1{animation-delay:-.45s}.pet .f2{animation-delay:-.3s}.pet .f3{animation-delay:-.15s}
@keyframes frame{0%{visibility:visible}25%,100%{visibility:hidden}}
.pets{list-style:none;padding:0;margin:0;display:grid;grid-template-columns:repeat(auto-fit,minmax(220px,1fr));gap:16px}
.pets li{background:var(--card);border:1px solid var(--line);border-radius:18px;padding:22px;text-align:center}
.pets .tile{display:grid;place-items:center;height:150px;margin:0 0 16px;border-radius:14px;background:var(--notch)}
.pets .pet{width:77px;height:84px}
.pets p{margin:0;color:var(--muted)}
@media (prefers-reduced-motion:reduce){.btn{transition:none}.btn:hover{transform:none}.scene .walker{animation:none;left:calc(50% - 22px)}.pet .f{animation:none}.pet .f1{visibility:visible}}
.grid{list-style:none;padding:0;margin:0;display:grid;grid-template-columns:repeat(auto-fit,minmax(280px,1fr));gap:16px}
.grid li{background:var(--card);border:1px solid var(--line);border-radius:18px;padding:22px}
.features{counter-reset:f}
.features li{position:relative;padding-top:58px}
.features li::before{counter-increment:f;content:counter(f,decimal-leading-zero);position:absolute;top:20px;left:22px;font-size:13px;line-height:26px;font-weight:600;font-variant-numeric:tabular-nums;color:var(--on-accent);background:var(--accent);border-radius:8px;padding:0 8px}
.grid p{margin:0;color:var(--muted)}
.note{color:var(--muted);font-size:15px;margin:16px 0 0}
.steps{list-style:none;padding:0;margin:0 0 8px;counter-reset:s;display:grid;gap:12px;max-width:640px}
.steps li{counter-increment:s;display:flex;gap:14px;align-items:center}
.steps li::before{content:counter(s);flex:none;width:34px;height:34px;border-radius:50%;display:grid;place-items:center;font-weight:600;font-size:15px;color:var(--on-accent);background:var(--accent)}
#install .note{margin-bottom:22px}
.facts{margin:0;max-width:820px}
.facts div{display:grid;grid-template-columns:200px 1fr;gap:4px 24px;padding:14px 2px;border-bottom:1px solid var(--line)}
.facts dt{font-weight:600}
.facts dd{margin:0;color:var(--muted)}
.faq{max-width:820px}
.faq details{border-bottom:1px solid var(--line)}
.faq summary{cursor:pointer;font-weight:600;list-style:none;display:flex;justify-content:space-between;align-items:center;gap:16px;padding:18px 2px;min-height:44px}
.faq summary::-webkit-details-marker{display:none}
.faq summary::after{content:"+";flex:none;font-size:22px;font-weight:400;line-height:1;color:var(--muted);transition:transform .2s}
.faq details[open] summary::after{transform:rotate(45deg)}
@media (prefers-reduced-motion:reduce){.faq summary::after{transition:none}}
.faq p{color:var(--muted);margin:0 0 18px;padding-right:32px}
.open{text-align:center}
.open h2{margin-bottom:12px}
.open p{color:var(--muted);max-width:620px;margin:0 auto 20px}
footer{max-width:1080px;margin:0 auto;padding:32px 24px 48px;border-top:1px solid var(--line);color:var(--muted);font-size:14px;text-align:center}
footer p{margin:6px 0}
footer a{display:inline-block;padding:4px 0;color:inherit}
@media (max-width:600px){
  body{font-size:16px}
  section{padding:56px 0}
  .top{padding:10px 16px}.top nav a{padding:0 10px}
  main{padding:0 18px}
  .scene{height:120px}.scene .notch{width:200px;margin-left:-100px}
  .eyebrow{border-radius:14px;font-size:13px}
  .ctas .btn{flex:1 1 100%}
  #install .ctas .btn{flex:0 1 auto}
  .facts div{grid-template-columns:1fr}
  .features li{padding:52px 18px 18px}.features li::before{top:16px;left:18px}
}
"""


def main():
    os.makedirs(os.path.join(OUT, "assets"), exist_ok=True)
    os.makedirs(os.path.join(OUT, "pt"), exist_ok=True)
    open(os.path.join(OUT, "assets", "site.css"), "w").write(CSS)
    open(os.path.join(OUT, "index.html"), "w").write(page(EN))
    open(os.path.join(OUT, "pt", "index.html"), "w").write(page(PT))
    open(os.path.join(OUT, "robots.txt"), "w").write(f"User-agent: *\nAllow: /\nSitemap: {SITE}sitemap.xml\n")
    open(os.path.join(OUT, "sitemap.xml"), "w").write(
        '<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:xhtml="http://www.w3.org/1999/xhtml">\n'
        + "".join(f'  <url><loc>{SITE}{p}</loc><lastmod>{LASTMOD}</lastmod>{ALTS}</url>\n' for p in ("", "pt/"))
        + "</urlset>\n")
    print(f"✓ docs/ built for LilBuddy {VERSION} with {len(PETS)} pets" + (f" ({SIZE_MB:.1f} MB)" if SIZE_MB else " (no DMG size yet)"))


if __name__ == "__main__":
    main()
