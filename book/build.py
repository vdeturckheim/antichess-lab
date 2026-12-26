"""Build the second edition. Run python book/build.py [--out DIR]."""
from argparse import ArgumentParser
from datetime import datetime, timezone
from html import escape
from itertools import groupby
from pathlib import Path
import os
import re
from tempfile import TemporaryDirectory
import uuid
from xml.etree import ElementTree
from zipfile import ZipFile, ZIP_DEFLATED, ZIP_STORED

from PIL import Image
from reportlab.lib.colors import HexColor
from reportlab.lib.styles import ParagraphStyle
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.pdfgen.canvas import Canvas
from reportlab.platypus import Paragraph

ROOT = Path(__file__).resolve().parent
TITLE = "How to Statistically Win at Antichess"
AUTHOR = "Antichess Lab"
NAVY, TEAL, GOLD, PAPER, GRAY = map(HexColor, (
    "#102c3b", "#006f64", "#e1a23a", "#fffaf0", "#49616a"))
W, H, X = 420, 630, 36
WIDTH = W - 2 * X
PER_PAGE = 12
TOKEN = re.compile(r"\*\*(.+?)\*\*|\[([^\]]+)\]\(((?:[^()\s]|\([^()\s]*\))+)\)|`([^`]+)`")


def parse(src):
    blocks, images, ids = [], {}, {}
    for i, part in enumerate(re.split(r"(?m)(?=^# )", src.strip()), 1):
        if not part.strip():
            continue
        head, *lines = part.strip().splitlines()
        if not head.startswith("# "):
            raise ValueError(f"Missing chapter title in chunk {i}")
        title = head[2:].strip()
        slug = re.sub(r"[^\w-]+", "-", title.lower()).strip("-")
        name = f"ch{len(blocks)+1:02d}"
        ids.setdefault(slug, name)
        ids[name] = name
        items = []
        for line in lines + [""]:
            line = line.strip()
            if not line:
                items.append(("break", ""))
            elif m := re.fullmatch(r"!\[(.*?)\]\((.*?)\)", line):
                caption, path = m.groups()
                file = (ROOT / path).resolve()
                if not file.is_relative_to(ROOT) or not file.is_file() or file.suffix.lower() != ".png":
                    raise ValueError(f"Expected a local PNG for {path}")
                images.setdefault(file, f"fig{len(images)+1:02d}.png")
                items.append(("figure", (caption, file)))
            elif line.startswith("## "):
                items.append(("h2", line[3:]))
            elif line.startswith(">"):
                items.append(("quote", line[1:].strip()))
            elif m := re.match(r"^\d+[.)]\s+(.*)$", line):
                items.append(("li", m[1]))
            elif items and items[-1][0] == "p":
                items[-1] = ("p", items[-1][1] + " " + line)
            else:
                items.append(("p", line))
        blocks.append((name, title, items))
    if not blocks:
        raise ValueError("Empty manuscript")
    return blocks, images, ids


def inline(src, ids, pdf=False):
    out = []
    start = 0
    for m in TOKEN.finditer(src):
        out.append(escape(src[start:m.start()]))
        bold, label, link, mono = m.groups()
        if bold or mono:
            tag = "b" if pdf else ("strong" if bold else "code")
            text = inline(bold, ids, pdf) if bold else escape(mono)
            out.append(f"<{tag}>{text}</{tag}>")
        else:
            if link.startswith("#"):
                key = ids[link[1:]]
                link = "#" + key if pdf else key + ".xhtml"
            elif not link.startswith(("https://", "http://", "mailto:")):
                raise ValueError(f"Use an absolute link or chapter anchor: {link}")
            text = inline(label, ids, pdf)
            href = escape(link)
            out.append(f'<a href="{href}" color="#006f64"><u>{text}</u></a>' if pdf
                       else f'<a href="{href}">{text}</a>')
        start = m.end()
    return "".join(out) + escape(src[start:])


def fonts():
    base = Path(os.environ.get("BOOK_FONTS", "/usr/share/fonts/truetype"))
    for family, choices in [("Text", ("LiberationSerif", "DejaVuSerif")),
                            ("Label", ("DejaVuSans", "LiberationSans"))]:
        for face in choices:
            for folder in base.glob("**/" + face + "-Bold.ttf"):
                regular = folder.with_name(face + "-Regular.ttf")
                if not regular.exists():
                    regular = folder.with_name(face + ".ttf")
                if regular.exists():
                    break
            else:
                continue
            break
        else:
            raise RuntimeError("Set BOOK_FONTS to a folder with DejaVu or Liberation TTF files")
        for tag, path in [(family, regular), (family+"B", folder)]:
            pdfmetrics.registerFont(TTFont(tag, str(path)))
        pdfmetrics.registerFontFamily(family, normal=family, bold=family+"B")


def para(text, font, size, leading, color=NAVY, center=False):
    return Paragraph(text, ParagraphStyle("book", fontName=font, fontSize=size,
                     leading=leading, textColor=color, alignment=int(center),
                     splitLongWords=True, allowWidows=True))


def layout(items, title, ids, scale, board):
    """Measure before painting. Only body copy and diagrams vary with density."""
    blocks, index = [], 0
    size = 12.8 * scale
    for kind, value in [("title", title)] + items:
        y, paints = 0, []
        if kind != "li":
            index = 0
        if kind == "break":
            continue
        if kind == "figure":
            caption, file = value
            with Image.open(file) as im:
                factor = min(WIDTH / im.width, board / im.height, board * 1.32 / im.width)
                w, h = im.width * factor, im.height * factor
            y -= h
            paints.append(("img", file, (W-w)/2, y, w, h))
            y -= 4
            if not caption:
                y -= 6
                blocks.append((kind,-y,paints))
                continue
            value = caption
        dx, inset, gap = 0, 0, size * .54
        text = inline(value, ids, True)
        if kind == "title":
            p = para(text, "TextB", 24*scale**.5, 26*scale**.5)
            gap = 12
        elif kind == "h2":
            y -= 3
            p = para(text, "LabelB", size*.91, size*1.15, TEAL)
            gap = 5
        elif kind == "quote":
            dx, inset = 12, 10
            p = para(text, "TextB", size*.98, size*1.22, TEAL)
        elif kind == "figure":
            p = para(text, "Label", 8.8, 11, GRAY, True)
        else:
            if kind == "li":
                index += 1
                dx = 21
                paints.append(("number", index, X, y-size*.86))
            p = para(text, "Text", size, size*1.25)
        _, height = p.wrap(WIDTH-dx-inset, H)
        y -= height
        if kind == "quote":
            paints.append(("bar", X, y, 2.5, height))
        paints.append(("text", p, X+dx, y))
        y -= gap
        blocks.append((kind,-y,paints))
    # Plan chapter breaks globally, keeping captions and paragraphs intact.
    capacity = H-104
    cost = {len(blocks):0}
    stop = {}
    for i in reversed(range(len(blocks))):
        free = capacity
        for j in range(i,len(blocks)):
            kind, height, _ = blocks[j]
            free -= height
            if free < 0:
                break
            if kind in ("title","h2") or j+1 not in cost:
                continue
            penalty = free**2 * (.32 if j+1==len(blocks) else 1)
            if free > .74*capacity:
                penalty += capacity**2
            score = penalty + cost[j+1]
            if score < cost.get(i,float("inf")):
                stop[i],cost[i] = j+1,score
    if 0 not in cost:
        raise ValueError(f"Oversize block in {title}")
    pages, i = [], 0
    while i < len(blocks):
        pages.append(blocks[i:stop[i]])
        i = stop[i]
    return pages


def pdf(path, chapters, ids):
    fonts()
    c = Canvas(str(path), pagesize=(W,H), pageCompression=1)
    c.setTitle(TITLE)
    c.setAuthor(AUTHOR)
    c.bookmarkPage("cover")
    c.addOutlineEntry("Cover", "cover")
    c.drawImage(str(ROOT/"cover.png"), 0, 0, W, H, mask="auto")
    c.showPage()
    count = (len(chapters)+PER_PAGE-1)//PER_PAGE

    starts, plans, folio = {}, {}, count+2
    for key,title,items in chapters:
        starts[key] = folio
        plans[key] = layout(items,title,ids,1,249)
        folio += len(plans[key])

    def label(x, y, text, size=8, color=TEAL, right=False):
        c.setFillColor(color)
        c.setFont("LabelB", size)
        (c.drawRightString if right else c.drawString)(x, y, text)

    def page(key, title, legend):
        if key:
            c.bookmarkPage(key)
            c.addOutlineEntry(title, key)
        c.setFillColor(PAPER)
        c.rect(0,0,W,H,fill=1,stroke=0)
        c.setFillColor(GOLD)
        c.rect(X,H-34,14,3,fill=1,stroke=0)
        label(X+21,H-35,legend)
        label(W-X,H-35,"ANTICHESS LAB",7,GRAY,True)
        c.setStrokeColor(HexColor("#ced9d3"))
        c.line(X,38,W-X,38)
        label(X,19,"CONTENTS",7.5)
        c.linkRect("", "toc1", (X,10,X+64,34), thickness=0)
        label(W-X,18,str(c.getPageNumber()),10,NAVY,True)

    for j in range(count):
        page(f"toc{j+1}", "Contents" if j==0 else f"Contents {j+1}", "SECOND EDITION")
        label(X,H-78,"Contents",23,NAVY)
        if count>1:
            label(W-X,H-77,f"{j+1} / {count}",9,GRAY,True)
        for k,(key,title,_) in enumerate(chapters[j*PER_PAGE:(j+1)*PER_PAGE]):
            n = j*PER_PAGE + k + 1
            y = H-99-k*38
            label(X,y-15,f"{n:02}",8)
            label(W-X,y-15,str(starts[key]),9,GRAY,True)
            for fs in (12.5,11.5,10.5,9.5,8.5):
                p=para(escape(title),"TextB",fs,fs+1)
                _,ph=p.wrap(WIDTH-51,H)
                if ph<=27:
                    break
            if ph>27:
                raise ValueError(f"Long contents title: {title}")
            p.drawOn(c,X+24,y-12-ph/2)
            c.linkRect("",key,(X,y-27,W-X,y+3),thickness=0)
        if j+1<count:
            label(W/2-28,19,"NEXT INDEX",7.5)
            c.linkRect("",f"toc{j+2}",(W/2-36,10,W/2+36,34),thickness=0)
        c.showPage()

    for n,(key,title,items) in enumerate(chapters,1):
        print(starts[key],len(plans[key]),title)
        for i,blocks in enumerate(plans[key]):
            page(None if i else key,title,f"CHAPTER {n:02}    /    {i+1} OF {len(plans[key])}")
            y = H-55
            for _,height,paints in blocks:
                c.saveState()
                c.translate(0,y)
                for kind,*args in paints:
                    if kind=="img":
                        c.drawImage(str(args[0]),*args[1:],mask="auto")
                    elif kind=="text":
                        args[0].drawOn(c,*args[1:])
                    elif kind=="number":
                        label(args[1],args[2],str(args[0])+".",9)
                    else:
                        c.setFillColor(GOLD)
                        c.rect(*args,fill=1,stroke=0)
                c.restoreState()
                y -= height
            c.showPage()
    c.save()

CSS = """
body {color:#102c3b;background:#fffaf0;margin:5%;font-family:serif;line-height:1.42}
h1 {font-size:1.85em;line-height:1.1;margin:.45em 0 .75em}
h2 {color:#006f64;font: bold 1.08em sans-serif}
a {color:#006f64}
.kicker,footer,figcaption {font: bold .8em/1.4 sans-serif;color:#006f64}
.kicker {letter-spacing:.12em}
footer {margin-top:2em;border-top:1px solid #a7c9c5;padding-top:1em}
figure {margin:1em auto;break-inside:avoid;text-align:center}
img {max-width:100%;height:auto}
figure img {width:80%;max-width:22em}
blockquote {margin:1em 0;padding-left:1em;border-left:.24em solid #e1a23a;color:#006f64;font-weight:bold}
li {margin-bottom:.6em}
.cover {margin:0;padding:0;text-align:center}
.cover img {max-height:98vh}
"""


def epub(path, chapters, images, ids):
    files, manifest, spine = {}, [], []
    def add(key, name, kind, data, prop=""):
        attrs = f' properties="{prop}"' if prop else ""
        manifest.append(f'<item id="{key}" href="{name}" media-type="{kind}"{attrs}/>')
        files[name] = data

    def section(key, title, body):
        xml = (f'<html xmlns="http://www.w3.org/1999/xhtml" xmlns:epub="http://www.idpf.org/2007/ops" '
               f'lang="en" xml:lang="en"><head><title>{escape(title)}</title>'
               f'<link rel="stylesheet" type="text/css" href="style.css"/></head>'
               f'<body class="{key}">{body}</body></html>')
        add(key,key+".xhtml","application/xhtml+xml",xml,"nav" if key=="toc" else "")
        spine.append(f'<itemref idref="{key}"/>')

    add("style","style.css","text/css",CSS)
    add("art","cover.png","image/png",(ROOT/"cover.png").read_bytes(),"cover-image")
    for file,name in images.items():
        add(name[:-4],name,"image/png",file.read_bytes())
    section("cover",TITLE,f'<div epub:type="cover"><img src="cover.png" alt="{TITLE} by {AUTHOR}"/></div>')
    links = "".join(f'<li><a href="{key}.xhtml">{escape(title)}</a></li>'
                    for key,title,_ in chapters)
    section("toc","Contents",f'<p class="kicker">{AUTHOR.upper()}</p><h1>{TITLE}</h1>'
            f'<nav epub:type="toc" id="toc"><h2>Contents</h2><ol>{links}</ol></nav>')
    for i,(key,title,items) in enumerate(chapters):
        body = [f'<section epub:type="chapter"><p class="kicker">CHAPTER {i+1:02d}</p>',
                f'<h1>{escape(title)}</h1>']
        for kind,group in groupby(items,key=lambda pair:pair[0]):
            if kind=="li":
                body.append("<ol>")
            for _,value in group:
                if kind=="break":
                    continue
                if kind=="figure":
                    caption,file = value
                    body.append(f'<figure><img src="{images[file]}" alt="{escape(caption)}"/>'
                                f'<figcaption>{inline(caption,ids)}</figcaption></figure>')
                else:
                    tag = "blockquote" if kind=="quote" else kind
                    body.append(f'<{tag}>{inline(value,ids)}</{tag}>')
            if kind=="li":
                body.append("</ol>")
        nav = ['<a href="toc.xhtml">Contents</a>']
        if i:
            nav.insert(0,f'<a href="{chapters[i-1][0]}.xhtml">Previous</a>')
        if i+1<len(chapters):
            nav.append(f'<a href="{chapters[i+1][0]}.xhtml">Next</a>')
        section(key,title,"".join(body)+'<footer>'+" · ".join(nav)+'</footer></section>')
    modified = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    uid = uuid.uuid5(uuid.NAMESPACE_DNS,TITLE+AUTHOR+"-2")
    files["package.opf"] = f"""<package xmlns="http://www.idpf.org/2007/opf" version="3.0" unique-identifier="uid">
<metadata xmlns:dc="http://purl.org/dc/elements/1.1/"><dc:identifier id="uid">urn:uuid:{uid}</dc:identifier>
<dc:title>{TITLE}</dc:title><dc:language>en</dc:language><dc:creator>{AUTHOR}</dc:creator>
<meta property="dcterms:modified">{modified}</meta></metadata>
<manifest>{''.join(manifest)}</manifest><spine>{''.join(spine)}</spine></package>"""
    with ZipFile(path,"w",compression=ZIP_DEFLATED) as z:
        z.writestr("mimetype","application/epub+zip",compress_type=ZIP_STORED)
        z.writestr("META-INF/container.xml",'<container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">'
                   '<rootfiles><rootfile full-path="EPUB/package.opf" media-type="application/oebps-package+xml"/></rootfiles></container>')
        for name,data in files.items():
            if name.endswith((".xhtml",".opf")):
                tree = ElementTree.fromstring(data)
                for el in tree.iter():
                    for attr in ("href","src"):
                        ref=el.get(attr)
                        if ref and ":" not in ref and ref not in files:
                            raise ValueError(f"Broken link from {name} to {ref}")
            z.writestr("EPUB/"+name,data)


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=ROOT)
    out = parser.parse_args().out
    out.mkdir(parents=True,exist_ok=True)
    chapters,images,ids = parse((ROOT/"chapters.md").read_text(encoding="utf-8-sig"))
    with TemporaryDirectory(dir=out) as tmp:
        dest = Path(tmp)
        pdf(dest/"antichess.pdf",chapters,ids)
        epub(dest/"antichess.epub",chapters,images,ids)
        for file in dest.iterdir():
            file.replace(out/file.name)
