# -*- coding: utf-8 -*-
"""
gerar_pdfs_final.py — Kyly Picking App · Documentação v2.0
Fontes TTF Arial para suporte completo a português (ã, ç, é, etc.)
"""
import os
from reportlab.lib.pagesizes import A4
from reportlab.lib.colors import HexColor, white
from reportlab.lib.units import cm
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib.enums import TA_LEFT, TA_CENTER
from reportlab.platypus import (
    BaseDocTemplate, PageTemplate, Frame, Paragraph, Spacer,
    Table, TableStyle, PageBreak, KeepTogether, HRFlowable
)
from reportlab.pdfgen import canvas as pdfcanvas
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from svglib.svglib import svg2rlg
from reportlab.graphics import renderPDF

# Registrar fontes TTF com suporte UTF-8
_FD = "C:/Windows/Fonts"
pdfmetrics.registerFont(TTFont('Arial',        f'{_FD}/arial.ttf'))
pdfmetrics.registerFont(TTFont('Arial-Bold',   f'{_FD}/arialbd.ttf'))
pdfmetrics.registerFont(TTFont('Arial-Italic', f'{_FD}/ariali.ttf'))
pdfmetrics.registerFontFamily('Arial', normal='Arial', bold='Arial-Bold',
                               italic='Arial-Italic', boldItalic='Arial-Bold')

KYLY_YELLOW = HexColor('#FCF10C')
KYLY_BLUE   = HexColor('#271463')
KYLY_RED    = HexColor('#CF2718')
KYLY_GRAY_L = HexColor('#f1f5f9')
KYLY_GRAY_T = HexColor('#64748b')
KYLY_BLACK  = HexColor('#1e1e2e')
GREEN_OK    = HexColor('#00a86b')
WARN_BG     = HexColor('#fff9e6')
ALERT_BG    = HexColor('#fde8e8')
OK_BG       = HexColor('#e8f5ee')

PAGE_W, PAGE_H = A4
DOCS_DIR = os.path.dirname(os.path.abspath(__file__))
LOGO_SVG = os.path.join(DOCS_DIR, 'kyly-logo.svg')


# ─── Helper: draw SVG logo ───────────────────────────────────────────────────
def draw_kyly_logo(c, x, y, w, h):
    d = svg2rlg(LOGO_SVG)
    if not d:
        return
    c.saveState()
    c.translate(x, y)
    c.scale(w / d.width, h / d.height)
    renderPDF.draw(d, c, 0, 0)
    c.restoreState()


# ─── Cover page ──────────────────────────────────────────────────────────────
def draw_cover(c, title, subtitle, tagline=None):
    """Capa com fundo azul Kyly, logo grande, título branco, rodapé UNIFEBE."""
    w, h = A4
    # Background
    c.setFillColor(KYLY_BLUE)
    c.rect(0, 0, w, h, fill=1, stroke=0)

    # Yellow accent bar at top
    c.setFillColor(KYLY_YELLOW)
    c.rect(0, h - 0.8 * cm, w, 0.8 * cm, fill=1, stroke=0)

    # Logo
    logo_w = 7 * cm
    logo_h = 3.5 * cm
    draw_kyly_logo(c, (w - logo_w) / 2, h - 0.8 * cm - logo_h - 1.5 * cm, logo_w, logo_h)

    # Title
    c.setFillColor(white)
    c.setFont('Arial-Bold', 28)
    title_y = h - 0.8 * cm - logo_h - 3.5 * cm
    c.drawCentredString(w / 2, title_y, title)

    # Yellow underline
    c.setStrokeColor(KYLY_YELLOW)
    c.setLineWidth(2)
    c.line(w / 4, title_y - 0.4 * cm, 3 * w / 4, title_y - 0.4 * cm)

    # Subtitle
    c.setFillColor(HexColor('#c8d8f0'))
    c.setFont('Arial', 13)
    c.drawCentredString(w / 2, title_y - 1.4 * cm, subtitle)

    # Tagline
    if tagline:
        c.setFillColor(HexColor('#aabbdd'))
        c.setFont('Arial-Italic', 11)
        c.drawCentredString(w / 2, title_y - 2.2 * cm, tagline)

    # Footer
    c.setFillColor(HexColor('#1a0d52'))
    c.rect(0, 0, w, 2.5 * cm, fill=1, stroke=0)
    c.setFillColor(white)
    c.setFont('Arial-Bold', 11)
    c.drawCentredString(w / 2, 1.3 * cm, 'UNIFEBE - Centro Universitário de Brusque')
    c.setFont('Arial', 9)
    c.setFillColor(HexColor('#aabbdd'))
    c.drawCentredString(w / 2, 0.7 * cm, 'Vinicius Fernandes / Ygor Luiz Volstein / Guilherme Fernando Lopes')

    c.showPage()


# ─── Page template callbacks ──────────────────────────────────────────────────
def make_page_callback(doc_name):
    def on_page(canvas, doc):
        w, h = A4
        # Header
        canvas.setFillColor(KYLY_BLUE)
        canvas.rect(0, h - 1.4 * cm, w, 1.4 * cm, fill=1, stroke=0)
        canvas.setFillColor(KYLY_YELLOW)
        canvas.rect(0, h - 1.4 * cm, w, 0.15 * cm, fill=1, stroke=0)
        # Logo small
        draw_kyly_logo(canvas, 1 * cm, h - 1.35 * cm, 2.5 * cm, 1.1 * cm)
        # Doc name in header
        canvas.setFillColor(white)
        canvas.setFont('Arial-Bold', 9)
        canvas.drawRightString(w - 1 * cm, h - 0.85 * cm, doc_name)

        # Footer
        canvas.setStrokeColor(KYLY_GRAY_T)
        canvas.setLineWidth(0.5)
        canvas.line(1 * cm, 1.2 * cm, w - 1 * cm, 1.2 * cm)
        canvas.setFillColor(KYLY_GRAY_T)
        canvas.setFont('Arial', 8)
        canvas.drawString(1 * cm, 0.6 * cm, doc_name)
        canvas.drawRightString(w - 1 * cm, 0.6 * cm, f'Página {doc.page}')
    return on_page


# ─── Styles ──────────────────────────────────────────────────────────────────
def make_styles():
    styles = {}
    styles['title'] = ParagraphStyle(
        'title', fontName='Arial-Bold', fontSize=22,
        textColor=KYLY_BLUE, alignment=TA_CENTER, spaceAfter=12)
    styles['section'] = ParagraphStyle(
        'section', fontName='Arial-Bold', fontSize=14,
        textColor=KYLY_BLUE, spaceBefore=16, spaceAfter=4)
    styles['subsection'] = ParagraphStyle(
        'subsection', fontName='Arial-Bold', fontSize=11,
        textColor=KYLY_BLUE, spaceBefore=10, spaceAfter=3)
    styles['body'] = ParagraphStyle(
        'body', fontName='Arial', fontSize=10,
        textColor=KYLY_BLACK, leading=15, spaceAfter=6)
    styles['body_sm'] = ParagraphStyle(
        'body_sm', fontName='Arial', fontSize=9,
        textColor=KYLY_BLACK, leading=13, spaceAfter=4)
    styles['note'] = ParagraphStyle(
        'note', fontName='Arial-Italic', fontSize=9,
        textColor=KYLY_GRAY_T, leading=13)
    styles['cell'] = ParagraphStyle(
        'cell', fontName='Arial', fontSize=8.5,
        textColor=KYLY_BLACK, leading=11, wordWrap='CJK')
    styles['cell_hdr'] = ParagraphStyle(
        'cell_hdr', fontName='Arial-Bold', fontSize=9,
        textColor=white, leading=12, wordWrap='CJK')
    return styles


# ─── kyly_table ──────────────────────────────────────────────────────────────
def kyly_table(data_raw, col_widths, stripe=True, styles=None):
    if styles is None:
        styles = make_styles()

    def wrap(val, is_header):
        if isinstance(val, str):
            st = styles['cell_hdr'] if is_header else styles['cell']
            return Paragraph(val, st)
        return val

    data = []
    for row_idx, row in enumerate(data_raw):
        is_hdr = (row_idx == 0)
        data.append([wrap(cell, is_hdr) for cell in row])

    n_rows = len(data)
    ts = TableStyle([
        ('VALIGN', (0, 0), (-1, -1), 'TOP'),
        ('BACKGROUND', (0, 0), (-1, 0), KYLY_BLUE),
        ('GRID', (0, 0), (-1, -1), 0.4, HexColor('#cbd5e1')),
        ('TOPPADDING', (0, 0), (-1, -1), 4),
        ('BOTTOMPADDING', (0, 0), (-1, -1), 4),
        ('LEFTPADDING', (0, 0), (-1, -1), 5),
        ('RIGHTPADDING', (0, 0), (-1, -1), 5),
    ])
    if stripe:
        for i in range(1, n_rows):
            bg = white if i % 2 == 1 else KYLY_GRAY_L
            ts.add('BACKGROUND', (0, i), (-1, i), bg)

    tbl = Table(data, colWidths=col_widths, repeatRows=1)
    tbl.setStyle(ts)
    return tbl


# ─── highlight_box ───────────────────────────────────────────────────────────
def highlight_box(text, box_type, styles):
    if box_type == 'DICA':
        bg = WARN_BG
        bar_color = KYLY_YELLOW
        label = 'DICA'
    elif box_type == 'ATENCAO':
        bg = ALERT_BG
        bar_color = KYLY_RED
        label = 'ATENÇÃO'
    elif box_type == 'SUCESSO':
        bg = OK_BG
        bar_color = GREEN_OK
        label = 'SUCESSO'
    else:
        bg = KYLY_GRAY_L
        bar_color = KYLY_BLUE
        label = box_type

    content = f'<b>{label}:</b> {text}'
    p = Paragraph(content, styles['body_sm'])

    bar_cell = Table(
        [['']],
        colWidths=[0.25 * cm],
        rowHeights=None
    )
    bar_cell.setStyle(TableStyle([
        ('BACKGROUND', (0, 0), (-1, -1), bar_color),
        ('TOPPADDING', (0, 0), (-1, -1), 0),
        ('BOTTOMPADDING', (0, 0), (-1, -1), 0),
        ('LEFTPADDING', (0, 0), (-1, -1), 0),
        ('RIGHTPADDING', (0, 0), (-1, -1), 0),
    ]))

    box = Table(
        [[bar_cell, p]],
        colWidths=[0.3 * cm, 17 * cm]
    )
    box.setStyle(TableStyle([
        ('BACKGROUND', (0, 0), (-1, -1), bg),
        ('VALIGN', (0, 0), (-1, -1), 'TOP'),
        ('TOPPADDING', (0, 0), (-1, -1), 6),
        ('BOTTOMPADDING', (0, 0), (-1, -1), 6),
        ('LEFTPADDING', (0, 0), (-1, -1), 0),
        ('RIGHTPADDING', (0, 0), (-1, -1), 6),
        ('ROUNDEDCORNERS', [3]),
    ]))
    return box


# ─── section_header ──────────────────────────────────────────────────────────
def section_header(num, title, styles):
    return [
        HRFlowable(width='100%', thickness=2, color=KYLY_YELLOW, spaceAfter=2),
        Paragraph(f'{num}. {title}', styles['section']),
    ]


# ─────────────────────────────────────────────────────────────────────────────
# PDF 1: uml-diagramas.pdf
# ─────────────────────────────────────────────────────────────────────────────
def gerar_uml(out_path, styles):
    doc_name = 'Diagramas UML — Kyly Picking App'
    story = []

    # ── Seção 1: Diagrama de Casos de Uso ─────────────────────────────────────
    story += section_header(1, 'Diagrama de Casos de Uso', styles)
    story.append(Paragraph(
        'O diagrama de casos de uso identifica os dois atores do sistema e as 11 funcionalidades '
        'que cada um pode executar. O ator principal é o Operador, que realiza todas as ações '
        'de picking; o Supervisor autoriza o acesso ao sistema bipando o crachá de turno.',
        styles['body']
    ))

    story.append(Paragraph('Atores do Sistema', styles['subsection']))
    story.append(kyly_table(
        [['Ator', 'Descrição'],
         ('Operador', 'Colaborador de expedição responsável pela coleta física das peças no galpão'),
         ('Supervisor', 'Responsável pelo turno; autoriza o acesso dos operadores ao sistema bipando o crachá de turno')],
        col_widths=[4 * cm, 13.5 * cm],
        styles=styles
    ))
    story.append(Spacer(1, 0.4 * cm))

    story.append(Paragraph('Casos de Uso', styles['subsection']))
    casos_de_uso = [
        ['UC', 'Ator', 'Caso de Uso', 'Descrição'],
        ('UC01', 'Supervisor + Operador', 'Identificar-se no coletor', 'Supervisor bipa crachá de turno; em seguida operador bipa crachá pessoal para abrir sessão'),
        ('UC02', 'Operador', 'Abrir caixa', 'Bipa a papeleta da caixa física para carregar a lista de itens a coletar'),
        ('UC03', 'Operador', 'Coletar peça', 'Bipa o código primário único da peça; sistema faz lookup em pecas, valida SKU, quantidade e peça única, e dá feedback visual/sonoro imediato'),
        ('UC04', 'Operador', 'Marcar item em falta', 'Sinaliza que um item não está disponível no endereço indicado'),
        ('UC05', 'Operador', 'Consultar endereços alternativos', 'Verifica outros endereços do galpão com saldo disponível para a mesma SKU'),
        ('UC06', 'Operador', 'Finalizar caixa', 'Encerra a coleta de uma caixa, gerando status finalizada ou parcial conforme os itens'),
        ('UC07', 'Operador', 'Salvar caixa como multi', 'Salva o progresso da caixa quando a coleta continuará em outro andar do galpão'),
        ('UC08', 'Operador', 'Retomar coleta de caixa aberta', 'Via menu "Retomar Pedido" (lista CaixasPendentesScreen) ou via bipagem de papeleta em andamento; exibe RetomadaCaixaScreen com progresso antes de continuar'),
        ('UC09', 'Operador', 'Operar em modo offline', 'Continua coletando sem conexão; registros locais sincronizados automaticamente ao reconectar'),
        ('UC10', 'Operador', 'Registrar peça sem saldo', 'Bipa peça cujo código único já foi consumido em qualquer pedido (jaFoiBipada global) ou item já completo; salva resultado duplicada e exibe "Peça sem saldo"'),
        ('UC11', 'Operador', 'Registrar divergência', 'Informa motivo de defeito físico de uma peça (suja, amassada, etc.) e a destina ao cestinho'),
    ]
    story.append(kyly_table(casos_de_uso, col_widths=[1.5 * cm, 3.5 * cm, 4.5 * cm, 8 * cm], styles=styles))
    story.append(Spacer(1, 0.4 * cm))

    # ── Seção 2: Diagrama de Classes ──────────────────────────────────────────
    story += section_header(2, 'Diagrama de Classes', styles)

    atrib_cols = [3.5 * cm, 3 * cm, 3.5 * cm, 7.5 * cm]
    atrib_hdr = ['Atributo', 'Tipo', 'Restrições', 'Descrição']

    def classe(nome, rows, rel_txt, nota=None):
        items = [Paragraph(nome, styles['subsection'])]
        items.append(kyly_table([atrib_hdr] + list(rows), col_widths=atrib_cols, styles=styles))
        if nota:
            items.append(Paragraph(nota, styles['note']))
        items.append(Paragraph(f'<i>Relacionamento: {rel_txt}</i>', styles['note']))
        items.append(Spacer(1, 0.3 * cm))
        return items

    story += classe('Turno', [
        ('id', 'int', 'PK, auto', 'Identificador único'),
        ('descricao', 'str(50)', 'NOT NULL', 'Descrição do turno, ex: 1º Turno'),
        ('hora_inicio', 'str(5)', 'NOT NULL', 'Horário de início, ex: 06:00'),
        ('hora_fim', 'str(5)', 'NOT NULL', 'Horário de término, ex: 14:00'),
        ('ativo', 'bool', 'default true', 'Indica se o turno está ativo'),
    ], '1 Turno → N Supervisor')

    story += classe('Supervisor', [
        ('id', 'int', 'PK, auto', 'Identificador único'),
        ('codigoBarras', 'str(20)', 'UNIQUE, NOT NULL', 'Código de barras do crachá do supervisor'),
        ('nome', 'str(100)', 'NOT NULL', 'Nome completo'),
        ('id_turno', 'int', 'FK → Turno', 'Turno ao qual pertence'),
        ('ativo', 'bool', 'default true', 'Indica se o supervisor está ativo'),
    ], 'N Supervisor → 1 Turno; 1 Supervisor → N Sessão')

    story += classe('Operador', [
        ('id', 'int', 'PK, auto', 'Identificador único'),
        ('cracha', 'str(10)', 'UNIQUE, NOT NULL', 'Código do crachá pessoal'),
        ('nome', 'str(100)', 'NOT NULL', 'Nome completo do operador'),
        ('ativo', 'bool', 'default true', 'Indica se o operador está ativo'),
    ], '1 Operador → N Sessão')

    story += classe('Sessão', [
        ('id', 'int', 'PK, auto', 'Identificador único'),
        ('id_supervisor', 'int', 'FK → Supervisor', 'Supervisor que autorizou'),
        ('id_operador', 'int', 'FK → Operador', 'Operador da sessão'),
        ('inicio', 'str', 'NOT NULL', 'Timestamp de início da sessão'),
        ('fim', 'str', 'nullable', 'Timestamp de encerramento da sessão'),
    ], '1 Sessão → N Coleta; 1 Sessão → N Divergência')

    story += classe('Produto', [
        ('id', 'int', 'PK, auto', 'Identificador único'),
        ('referencia', 'str(20)', 'NOT NULL', 'Código de referência, ex: 2000183'),
        ('cor', 'str(10)', 'NOT NULL', 'Código da cor, ex: 8532'),
        ('tamanho', 'str(10)', 'NOT NULL', 'Tamanho da peça, ex: 4'),
        ('descricao', 'str(200)', 'NOT NULL', 'Descrição do produto'),
    ], '1 Produto → N Peça; 1 Produto → N ItemCaixa; 1 Produto → N Estoque; 1 Produto → N Divergência')

    story += classe('Peça', [
        ('id', 'int', 'PK, auto', 'Identificador único da peça física'),
        ('id_produto', 'int', 'FK → Produto', 'SKU ao qual a peça pertence'),
        ('codigoBarras', 'str(50)', 'UNIQUE, NOT NULL', 'Código primário único da etiqueta da peça (lido pelo laser)'),
    ], 'N Peça → 1 Produto')

    story += classe('EndereçoEstoque', [
        ('id', 'int', 'PK, auto', 'Identificador único'),
        ('codigo', 'str(20)', 'UNIQUE, NOT NULL', 'Código pré-composto exibido na tela, ex: C37.09.6B'),
        ('corredor', 'str(10)', 'NOT NULL', 'Andar/corredor/rua do galpão — letra + número, ex: C37'),
        ('secao', 'str(5)', 'NOT NULL', 'Seção dentro do corredor, ex: 09'),
        ('posicaoNivel', 'str(10)', 'NOT NULL', 'Posição e nível na prateleira, ex: 6B'),
    ], '1 Endereço → N ItemCaixa; 1 Endereço → N Estoque',
        nota='corredor=C37 (andar/corredor/rua), secao=09 (seção dentro do corredor), '
             'posicaoNivel=6B (posição e nível). Regra: corredor + "." + secao + "." + posicaoNivel = C37.09.6B.')

    story += classe('Estoque', [
        ('id', 'int', 'PK, auto', 'Identificador único'),
        ('id_produto', 'int', 'FK → Produto', 'Produto armazenado'),
        ('id_endereco', 'int', 'FK → EndereçoEstoque', 'Endereço físico'),
        ('quantidade', 'int', 'default 0', 'Quantidade disponível'),
    ], 'N Estoque → 1 Endereço; N Estoque → 1 Produto')

    story += classe('Pedido', [
        ('id', 'int', 'PK, auto', 'Identificador único'),
        ('numero', 'str(20)', 'NOT NULL', 'Número do pedido, ex: PED-2026-001'),
        ('cliente', 'str(100)', 'NOT NULL', 'Nome do cliente/lojista'),
        ('dataCriacao', 'str', 'NOT NULL', 'Data de criação do pedido'),
        ('status', 'str(10)', 'default ABERTO', 'Status do pedido (ABERTO, etc.)'),
    ], '1 Pedido → N Caixa')

    story += classe('Caixa', [
        ('id', 'int', 'PK, auto', 'Identificador único'),
        ('numeroPapeleta', 'str(20)', 'UNIQUE, NOT NULL', 'Código da etiqueta da caixa'),
        ('tipo', 'str(10)', 'default NORMAL', 'Tipo da caixa: NORMAL ou MULTI'),
        ('id_pedido', 'int', 'FK → Pedido', 'Pedido ao qual pertence'),
        ('status', 'StatusCaixa', 'NOT NULL', 'Estado atual da caixa'),
        ('dataInicio', 'str', 'nullable', 'Início do picking'),
        ('dataFim', 'str', 'nullable', 'Encerramento do picking'),
    ], '1 Caixa → N ItemCaixa')

    story += classe('ItemCaixa', [
        ('id', 'int', 'PK, auto', 'Identificador único'),
        ('id_caixa', 'int', 'FK → Caixa', 'Caixa a que pertence o item'),
        ('id_produto', 'int', 'FK → Produto', 'Produto a coletar'),
        ('id_endereco', 'int', 'FK → EndereçoEstoque', 'Endereço de retirada'),
        ('qtdPlanejada', 'int', 'NOT NULL', 'Quantidade total a coletar'),
        ('qtdColetada', 'int', 'default 0', 'Quantidade já coletada'),
        ('status', 'StatusItem', 'default pendente', 'Estado da coleta do item'),
    ], '1 ItemCaixa → N Coleta')

    story += classe('Coleta', [
        ('id', 'int', 'PK, auto', 'Identificador único'),
        ('id_item_caixa', 'int', 'FK → ItemCaixa', 'Item ao qual a bipagem se refere'),
        ('id_sessao', 'int', 'FK → Sessão', 'Sessão de trabalho'),
        ('id_produto', 'int', 'FK → Produto', 'Produto bipado'),
        ('codigoBarrasPeca', 'str(50)', 'NOT NULL', 'Código de barras lido pelo scanner'),
        ('dataHora', 'str', 'NOT NULL', 'Timestamp da bipagem'),
        ('resultado', 'ResultadoColeta', 'NOT NULL', 'Classificação da bipagem'),
    ], '')

    story += classe('Divergência', [
        ('id', 'int', 'PK, auto', 'Identificador único'),
        ('id_sessao', 'int', 'FK → Sessão', 'Sessão de registro'),
        ('id_produto', 'int', 'FK → Produto, nullable', 'Produto com defeito se identificado'),
        ('codigoLido', 'str(50)', 'nullable', 'Código lido se disponível'),
        ('motivo', 'MotivoDivergência', 'NOT NULL', 'Motivo do defeito'),
        ('dtRegistro', 'str', 'NOT NULL', 'Timestamp do registro'),
    ], '')

    story.append(Paragraph('Tipos Enumerados', styles['subsection']))
    story.append(kyly_table(
        [['Tipo Enumerado', 'Valores', 'Utilização'],
         ('StatusCaixa', 'aguardando | emColeta | finalizada | parcial | multiSalva', 'Estado do ciclo de vida de uma caixa de picking'),
         ('StatusItem', 'pendente | completo | emFalta', 'Estado de cada item dentro da caixa'),
         ('ResultadoColeta', 'valida | skuInvalida | duplicada', 'Classificação de cada bipagem — valida incrementa contador; skuInvalida e duplicada são erros auditados'),
         ('MotivoDivergência', 'pecaSuja | pecaAmassada | pecaDescasada | pecaSemLeitura | tagErrada', 'Motivo do descarte de peça com defeito físico'),
         ],
        col_widths=[4 * cm, 6 * cm, 7.5 * cm],
        styles=styles
    ))
    story.append(Spacer(1, 0.4 * cm))

    # ── Seção 3: Diagrama de Sequência — UC01: Login ─────────────────────────
    story += section_header(3, 'Diagrama de Sequência — UC01: Login', styles)
    story.append(Paragraph(
        'Detalha a interação temporal do fluxo de identificação com dois atores simultâneos: '
        'o Supervisor (etapa 1) e o Operador (etapa 2). As notas de laser indicam quando o '
        'hardware de leitura é habilitado e desabilitado.',
        styles['body']
    ))

    story.append(Paragraph('Fluxo Principal', styles['subsection']))
    seq_login = [
        ['#', 'Ator / Componente', 'Ação', 'Resposta'],
        ('1', 'Sistema', 'Laser habilitado', 'Tela aguarda bipagem do supervisor'),
        ('2', 'Supervisor', 'Bipa código do supervisor', '—'),
        ('3', 'Sistema', 'Laser desligado', '—'),
        ('4', 'App → API', 'POST /auth/supervisor {codigo}', '—'),
        ('5', 'API → Banco', 'SELECT * FROM supervisores WHERE codigo = ?', 'Retorna Supervisor + Turno'),
        ('6', 'API → App', '200 {supervisor, turno}', 'Exibe turno ativo — Etapa 2/2'),
        ('7', 'Sistema', 'Laser habilitado', 'Tela aguarda bipagem do operador'),
        ('8', 'Operador', 'Bipa crachá pessoal', '—'),
        ('9', 'Sistema', 'Laser desligado', '—'),
        ('10', 'App → API', 'POST /auth/sessao {idSupervisor, cracha}', '—'),
        ('11', 'API → Banco', 'SELECT * FROM operadores WHERE cracha = ?', 'Retorna Operador'),
        ('12', 'API → Banco', 'INSERT INTO sessoes (...)', 'Retorna {idSessao}'),
        ('13', 'API → App', '200 {operador, idSessao}', 'Exibe Menu Principal'),
    ]
    story.append(kyly_table(seq_login, col_widths=[0.7 * cm, 3.8 * cm, 5.5 * cm, 7.5 * cm], styles=styles))
    story.append(Spacer(1, 0.3 * cm))

    story.append(Paragraph('Fluxos Alternativos', styles['subsection']))
    story.append(kyly_table(
        [['Condição', 'Resultado'],
         ('Supervisor inválido ou inativo', '403 "Supervisor não autorizado" → sinal vermelho → laser reativado para nova tentativa'),
         ('Crachá de operador inválido', '403 "Crachá inválido" → sinal vermelho → laser reativado'),
         ],
        col_widths=[5 * cm, 12.5 * cm], styles=styles
    ))
    story.append(Spacer(1, 0.3 * cm))

    story.append(Paragraph('Pontos UML Demonstrados', styles['subsection']))
    story.append(kyly_table(
        [['Elemento UML', 'Aplicação no Diagrama'],
         ('Dois atores', 'Supervisor e Operador participam com papéis temporalmente distintos'),
         ('Notas de laser', 'Laser ativo apenas nos momentos de bipagem — restrição de hardware'),
         ('Fragmentos alt aninhados', 'Supervisor inválido vs. operador inválido como caminhos alternativos independentes'),
         ('Retornos HTTP', '200 / 403 documentam o contrato da API REST'),
         ],
        col_widths=[5 * cm, 12.5 * cm], styles=styles
    ))
    story.append(Spacer(1, 0.4 * cm))

    # ── Seção 4: Diagrama de Sequência — UC03: Coletar Peça ───────────────────
    story += section_header(4, 'Diagrama de Sequência — UC03: Coletar Peça', styles)
    story.append(Paragraph(
        'Interação temporal completa da coleta com três caminhos de validação: peça válida '
        '(resultado valida), SKU não pertence (resultado skuInvalida) e peça já bipada '
        '(resultado duplicada — UC10). A distinção entre 1 bipe e 2 bipes também está representada.',
        styles['body']
    ))

    story.append(Paragraph('Fluxo Principal (Caminho A — resultado valida)', styles['subsection']))
    seq_coleta_a = [
        ['#', 'Componente', 'Ação'],
        ('1', 'Sistema', 'Laser habilitado — tela aguarda bipagem'),
        ('2', 'Operador', 'Bipa peça (código primário único)'),
        ('3', 'Sistema', 'Laser desligado'),
        ('4', 'App → API', 'POST /coleta {idCaixa, codigoBarras}'),
        ('5', 'API → Banco', 'getProdutoPorCodigoBarras(codigoBarras) → JOIN produto + peca'),
        ('6', 'API', 'Valida: produto não nulo E produto.id == item.idProduto'),
        ('7', 'API → Banco', 'jaFoiBipada(codigoBarras) → busca global em coletas resultado=valida'),
        ('8', 'API', 'Valida: jaBipada == false E item.estaCompleto == false'),
        ('A1', 'ItemCaixa', 'registrarColeta(codigoBarras) → qtdColetada++'),
        ('A2', 'Coleta', 'Cria registro com resultado = valida → INSERT INTO coletas'),
        ('A3', 'Sistema', 'Verifica se qtdColetada == qtdPlanejada'),
        ('A3a', 'App', 'Se incompleta: 1 bipe simples + verde → aguarda próxima peça'),
        ('A3b', 'App', 'Se SKU completa: 2 bipes + verde → verifica finalização da caixa'),
        ('A4a', 'App', 'Todos itens completos: caixas.status = finalizada → tela Caixa Finalizada'),
        ('A4b', 'App', 'Ainda há pendentes: exibe próximo endereço'),
    ]
    story.append(kyly_table(seq_coleta_a, col_widths=[1 * cm, 3.5 * cm, 13 * cm], styles=styles))
    story.append(Spacer(1, 0.25 * cm))

    story.append(Paragraph('Caminho B — resultado duplicada (peça sem saldo)', styles['subsection']))
    story.append(kyly_table(
        [['#', 'Componente', 'Ação'],
         ('B1', 'API', 'jaFoiBipada(codigoBarras) == true OR item.estaCompleto == true'),
         ('B2', 'Coleta', 'Cria registro com resultado = duplicada → INSERT INTO coletas'),
         ('B3', 'App', '"Peça sem saldo" → bipe 2s + vermelho'),
         ('B4', 'Operador', 'Confirma para prosseguir; qtd_coletada NÃO é incrementado'),
         ],
        col_widths=[1 * cm, 3.5 * cm, 13 * cm], styles=styles
    ))
    story.append(Spacer(1, 0.25 * cm))

    story.append(Paragraph('Caminho C — resultado skuInvalida (SKU não pertence)', styles['subsection']))
    story.append(kyly_table(
        [['#', 'Componente', 'Ação'],
         ('C1', 'API', 'getProdutoPorCodigoBarras(codigoBarras) retornou null OU produto.id ≠ item.idProduto'),
         ('C2', 'Coleta', 'Cria registro com resultado = skuInvalida → INSERT INTO coletas'),
         ('C3', 'App', '"SKU não pertence à caixa" → bipe 2s + vermelho'),
         ('C4', 'Operador', 'Devolve a peça ao endereço e bipa a correta'),
         ],
        col_widths=[1 * cm, 3.5 * cm, 13 * cm], styles=styles
    ))
    story.append(Spacer(1, 0.25 * cm))

    story.append(Paragraph('Pontos UML Demonstrados', styles['subsection']))
    story.append(kyly_table(
        [['Elemento UML', 'Aplicação no Diagrama'],
         ('3 caminhos de resultado', 'valida, duplicada e skuInvalida espelham o enum ResultadoColeta'),
         ('Auditoria total', 'Todas as leituras (incluindo inválidas) são persistidas em coletas'),
         ('Distinção de sinais', '1 bipe (valida, incompleta) · 2 bipes (SKU completa) · bipe 2s (skuInvalida/duplicada)'),
         ('Alt aninhado', 'Verificação de finalização da caixa é uma decisão dentro do caminho ok'),
         ('Mensagem reflexiva', 'ItemCaixa → ItemCaixa e Caixa → Caixa representam operações internas'),
         ],
        col_widths=[5 * cm, 12.5 * cm], styles=styles
    ))
    story.append(Spacer(1, 0.4 * cm))

    # ── Seção 5: Diagrama de Atividade ────────────────────────────────────────
    story += section_header(5, 'Diagrama de Atividade', styles)
    story.append(Paragraph(
        'Fluxo de trabalho completo do processo de picking, da identificação ao destino final. '
        'Inclui o tratamento de peça com defeito (cestinhos de divergências) e o feedback de '
        'peça sem saldo, além dos três caminhos de finalização: Finalizada, Parcial e Multi.',
        styles['body']
    ))

    story.append(Paragraph('Nós e Atividades', styles['subsection']))
    ativ_nos = [
        ['Nó', 'Tipo', 'Descrição'],
        ('● (Início)', 'Nó inicial', 'Ponto de partida do processo'),
        ('Bipar código do supervisor', 'Ação', 'Laser ativo; supervisor bipa crachá de turno'),
        ('Bipar crachá do operador', 'Ação', 'Laser ativo; operador bipa crachá pessoal'),
        ('Bipar papeleta da caixa', 'Ação', 'Laser ativo; operador bipa etiqueta da caixa'),
        ('Exibir endereço · SKU · qtd', 'Ação', 'Tela mostra endereço, referência, cor, tamanho e contador'),
        ('Peça encontrada?', 'Decisão', 'Verifica disponibilidade no endereço'),
        ('Peça em bom estado?', 'Decisão', 'Verifica integridade física da peça'),
        ('Registrar divergência', 'Ação', 'Operador registra motivo e deposita no cestinho → loop volta ao endereço'),
        ('Bipar peça', 'Ação', 'Laser ativo; operador bipa código único da peça (código primário)'),
        ('SKU pertence à caixa?', 'Decisão', 'Sistema valida se a SKU lida faz parte do pedido'),
        ('Peça já bipada?', 'Decisão', 'Sistema verifica duplicata em coletas'),
        ('Bipe 2s vermelho (SKU errada)', 'Ação', 'Feedback de erro — SKU não pertence → loop volta ao endereço'),
        ('Bipe 2s vermelho (Sem saldo)', 'Ação', 'Feedback de erro — código duplicado → loop volta ao endereço'),
        ('1 bipe + verde', 'Ação', 'Confirmação de bipagem válida, SKU incompleta'),
        ('SKU completa?', 'Decisão', 'Verifica qtdColetada == qtdPlanejada'),
        ('2 bipes + verde', 'Ação', 'SKU completa; sistema avança para próximo item'),
        ('Caixa finalizada?', 'Decisão', 'Verifica se todos os itens foram resolvidos'),
        ('Marcar Item em Falta', 'Ação', 'Operador sinaliza item indisponível'),
        ('Continuar em outro andar?', 'Decisão', 'Operador decide se a coleta continuará no próximo andar'),
        ('Salvar como Multi', 'Ação', 'Sistema salva progresso com status multiSalva'),
        ('Caixa Finalizada', 'Fim parcial', 'Caixa fechada e destinada à expedição (verde)'),
        ('Caixa Parcial', 'Fim parcial', 'Caixa enviada para prateleiras de Caixas Abertas (laranja)'),
        ('Caixa Multi', 'Fim parcial', 'Caixa destinada ao local de Multis (roxo)'),
        ('◉ (Fim)', 'Nó final', 'Caixa processada e encaminhada'),
    ]
    story.append(kyly_table(ativ_nos, col_widths=[5 * cm, 3 * cm, 9.5 * cm], styles=styles))
    story.append(Spacer(1, 0.3 * cm))

    story.append(Paragraph('Pontos UML Demonstrados', styles['subsection']))
    story.append(kyly_table(
        [['Elemento UML', 'Aplicação no Diagrama'],
         ('Nó inicial (●) e nó final (◉)', 'Notação UML padrão para início e fim de atividade'),
         ('Branch de peça com defeito', 'D1B — peça disponível mas rejeitada → cestinho → loop volta ao endereço'),
         ('Distinção de erros', 'D2B distingue duplicata de SKU errada — dois feedbacks vermelhos diferentes'),
         ('3 caminhos de finalização', 'finalizada (verde) · parcial (laranja) · multiSalva (roxo)'),
         ('Codificação por cor', 'Verde = sucesso · Vermelho = exceção · Amarelo = decisão · Laranja = divergência'),
         ],
        col_widths=[5 * cm, 12.5 * cm], styles=styles
    ))
    story.append(Spacer(1, 0.4 * cm))

    # ── Seção 6: Diagrama de Estados — Caixa ─────────────────────────────────
    story += section_header(6, 'Diagrama de Estados — Caixa', styles)
    story.append(Paragraph(
        'Ciclo de vida completo da entidade Caixa. Cada estado corresponde a um valor do tipo '
        'status_caixa no PostgreSQL. As transições mostram evento e ação (evento / ação).',
        styles['body']
    ))

    story.append(Paragraph('Estados', styles['subsection']))
    story.append(kyly_table(
        [['Estado', 'Valor no Banco', 'Descrição'],
         ('AGUARDANDO', 'aguardando', 'Caixa cadastrada no sistema, aguardando início do picking'),
         ('EM_COLETA', 'emColeta', 'Caixa aberta pelo operador; picking em andamento — estado principal'),
         ('FINALIZADA', 'finalizada', 'Todos os itens foram coletados com sucesso'),
         ('PARCIAL', 'parcial', 'Coleta encerrada com um ou mais itens em falta'),
         ('MULTI_SALVA', 'multiSalva', 'Coleta interrompida para continuar em outro andar'),
         ],
        col_widths=[4 * cm, 3.5 * cm, 10 * cm], styles=styles
    ))
    story.append(Spacer(1, 0.3 * cm))

    story.append(Paragraph('Transições', styles['subsection']))
    story.append(kyly_table(
        [['Estado Origem', 'Evento', 'Ação', 'Estado Destino'],
         ('—', 'Cadastrada no sistema', '—', 'AGUARDANDO'),
         ('AGUARDANDO', 'Bipa papeleta', 'data_inicio = now()', 'EM_COLETA'),
         ('EM_COLETA', 'Bipa peça válida (SKU incompleta)', 'qtd_coletada++', 'EM_COLETA (self-transition)'),
         ('EM_COLETA', 'Última peça — todos itens completos', '—', 'FINALIZADA'),
         ('EM_COLETA', 'Operador salva para outro andar', '—', 'MULTI_SALVA'),
         ('EM_COLETA', 'Finaliza com itens em falta', '—', 'PARCIAL'),
         ('MULTI_SALVA', 'Bipa papeleta (outro andar)', '—', 'EM_COLETA'),
         ('FINALIZADA', 'Caixa fechada e destinada', '—', '◉ (fim)'),
         ('PARCIAL', 'Enviada para Caixas Abertas', '—', '◉ (fim)'),
         ],
        col_widths=[3.5 * cm, 5.5 * cm, 3.5 * cm, 5 * cm], styles=styles
    ))
    story.append(Spacer(1, 0.3 * cm))

    story.append(Paragraph('Pontos UML Demonstrados', styles['subsection']))
    story.append(kyly_table(
        [['Elemento UML', 'Aplicação no Diagrama'],
         ('Self-transition', 'Em EM_COLETA: cada bipagem válida mantém o estado mas incrementa o contador'),
         ('Pseudo-estado de escolha', 'Roteamento condicional após a última peça — verifica se caixa está 100% completa'),
         ('Transições com ações', 'Sintaxe evento / ação documenta efeitos colaterais no banco'),
         ('Mapeamento com o banco', 'Cada estado é um valor do tipo enum status_caixa'),
         ],
        col_widths=[5 * cm, 12.5 * cm], styles=styles
    ))
    story.append(Spacer(1, 0.4 * cm))

    # ── Seção 7: Diagrama de Estados — ItemCaixa ──────────────────────────────
    story += section_header(7, 'Diagrama de Estados — ItemCaixa', styles)
    story.append(Paragraph(
        'Ciclo de vida da entidade ItemCaixa — a granularidade mais fina do processo de picking. '
        'Cada item representa uma SKU específica dentro de uma caixa. O status do item determina '
        'se o sistema avança para o próximo endereço ou encerra com pendências.',
        styles['body']
    ))

    story.append(Paragraph('Estados', styles['subsection']))
    story.append(kyly_table(
        [['Estado', 'Valor no Banco', 'Descrição'],
         ('PENDENTE', 'pendente', 'Item cadastrado, aguardando coleta; qtdColetada entre 0 e qtdPlanejada - 1'),
         ('COMPLETO', 'completo', 'Todas as peças foram coletadas; qtdColetada == qtdPlanejada'),
         ('EM_FALTA', 'emFalta', 'Item marcado como indisponível; coleta da SKU pulada'),
         ],
        col_widths=[4 * cm, 3.5 * cm, 10 * cm], styles=styles
    ))
    story.append(Spacer(1, 0.3 * cm))

    story.append(Paragraph('Transições', styles['subsection']))
    story.append(kyly_table(
        [['Estado Origem', 'Evento', 'Condição', 'Estado Destino'],
         ('—', 'Item cadastrado no pedido', '—', 'PENDENTE'),
         ('PENDENTE', 'Bipa peça válida', 'qtdColetada < qtdPlanejada', 'PENDENTE (self-transition; qtdColetada++)'),
         ('PENDENTE', 'Bipa peça válida', 'qtdColetada == qtdPlanejada', 'COMPLETO'),
         ('PENDENTE', 'Operador marca "Retirar Item em Falta"', '—', 'EM_FALTA'),
         ('COMPLETO', 'Sistema avança', '—', '◉ (próximo item)'),
         ('EM_FALTA', 'SKU pulada', 'Caixa candidata a parcial', '◉ (próximo item)'),
         ],
        col_widths=[3.5 * cm, 5.5 * cm, 3.5 * cm, 5 * cm], styles=styles
    ))
    story.append(Spacer(1, 0.3 * cm))

    story.append(Paragraph('Relação com o Status da Caixa', styles['subsection']))
    story.append(kyly_table(
        [['Condição de Agregação dos Itens', 'Status Resultante da Caixa'],
         ('Todos os itens com status completo', 'finalizada'),
         ('Pelo menos um item com status emFalta', 'parcial'),
         ('Coleta interrompida (independente dos itens)', 'multiSalva'),
         ],
        col_widths=[9 * cm, 8.5 * cm], styles=styles
    ))
    story.append(Spacer(1, 0.3 * cm))

    story.append(Paragraph('Pontos UML Demonstrados', styles['subsection']))
    story.append(kyly_table(
        [['Elemento UML', 'Aplicação no Diagrama'],
         ('Self-transition', 'Em PENDENTE: cada bipagem que não completa a SKU mantém o estado'),
         ('Pseudo-estado de escolha', 'Após incrementar qtdColetada, sistema decide se SKU está completa'),
         ('Dois estados finais distintos', 'COMPLETO (coletado) e EM_FALTA (pulado por desabastecimento)'),
         ('Complementaridade', 'O status da Caixa (seção 6) depende da agregação dos status de todos os seus itens'),
         ('Mapeamento com o banco', 'Valores do enum status_item = pendente · completo · emFalta'),
         ],
        col_widths=[5 * cm, 12.5 * cm], styles=styles
    ))
    story.append(Spacer(1, 0.3 * cm))

    # ── Seção 8: Diagrama de Componentes — Navegação de Telas ────────────────
    story += section_header(8, 'Diagrama de Componentes — Navegação de Telas', styles)
    story.append(Paragraph(
        'Mapa de navegação entre as 8 telas do aplicativo. Cada nó é uma Screen Flutter registrada '
        'no MaterialApp; as arestas representam chamadas pushNamed / pushReplacementNamed com suas '
        'condições de transição. O diagrama interativo (flowchart Mermaid) está disponível em '
        'uml-diagrams.html. Abaixo: inventário de telas, mapa completo de transições e detalhamento do UC08.',
        styles['body']
    ))
    story.append(Spacer(1, 0.25 * cm))

    # Tabela 1 — Inventário de telas
    story.append(Paragraph('Inventário de Telas', styles['subsection']))
    story.append(kyly_table(
        [['Rota', 'Screen', 'Tipo', 'Responsabilidade'],
         ('/', 'SplashScreen', 'Boot', 'Inicializacao e redirecionamento para login'),
         ('/login-supervisor', 'LoginSupervisorScreen', 'Auth', 'Bipagem do codigo do supervisor / turno'),
         ('/login-operador', 'LoginOperadorScreen', 'Auth', 'Bipagem do cracha do operador'),
         ('/menu', 'MenuScreen', 'Hub', 'Menu principal: modulos, stats do dia, badge de pendentes, sync'),
         ('/abrir-caixa', 'AbrirCaixaScreen', 'Picking', 'Bipagem de papeleta — detecta se e nova ou retomada'),
         ('/caixas-pendentes', 'CaixasPendentesScreen', 'Picking', 'NOVA — Lista caixas emColeta/multiSalva com progresso (Fluxo A)'),
         ('/retomada-caixa', 'RetomadaCaixaScreen', 'Picking', 'NOVA — Resumo de progresso, botoes "Continuar" e "Bipar outra"'),
         ('/coleta', 'ColetaScreen', 'Picking', 'Coleta ativa: bipagem de pecas, feedbacks, finalizacao'),
         ],
        col_widths=[3.8 * cm, 4.5 * cm, 2.5 * cm, 6.7 * cm], styles=styles
    ))
    story.append(Spacer(1, 0.35 * cm))

    # Tabela 2 — Mapa completo de transições
    story.append(Paragraph('Mapa de Transicoes (grafo de navegacao)', styles['subsection']))
    story.append(kyly_table(
        [['De (Screen)', 'Acao / Condicao', 'Para (Screen)', 'Metodo'],
         ('SplashScreen', 'auto', 'LoginSupervisorScreen', 'pushReplacementNamed'),
         ('LoginSupervisorScreen', 'supervisor valido', 'LoginOperadorScreen', 'pushReplacementNamed'),
         ('LoginSupervisorScreen', 'codigo invalido', 'LoginSupervisorScreen', 'snackbar + retry'),
         ('LoginOperadorScreen', 'cracha valido', 'MenuScreen', 'pushReplacementNamed'),
         ('LoginOperadorScreen', 'cracha invalido', 'LoginOperadorScreen', 'snackbar + retry'),
         ('MenuScreen', '"Montar Pedido"', 'AbrirCaixaScreen', 'pushNamed'),
         ('MenuScreen', '"Retomar Pedido" (Fluxo A)', 'CaixasPendentesScreen', 'pushNamed'),
         ('MenuScreen', '"Sair" confirmado', 'LoginSupervisorScreen', 'pushReplacementNamed'),
         ('AbrirCaixaScreen', 'isRetomada = false (nova)', 'ColetaScreen', 'pushReplacementNamed'),
         ('AbrirCaixaScreen', 'isRetomada = true (Fluxo B)', 'RetomadaCaixaScreen', 'pushReplacementNamed'),
         ('CaixasPendentesScreen', 'seleciona caixa', 'RetomadaCaixaScreen', 'pushNamed'),
         ('CaixasPendentesScreen', 'voltar', 'MenuScreen', 'pop'),
         ('RetomadaCaixaScreen', '"Continuar Coleta"', 'ColetaScreen', 'pushNamed'),
         ('RetomadaCaixaScreen', '"Bipar outra caixa"', 'AbrirCaixaScreen', 'pop'),
         ('ColetaScreen', 'finalizada / parcial / multiSalva', 'MenuScreen', 'pop (via picking)'),
         ('ColetaScreen', 'proximo item', 'ColetaScreen', 'setState interno'),
         ],
        col_widths=[4.5 * cm, 4.8 * cm, 4.2 * cm, 4.0 * cm], styles=styles
    ))
    story.append(Spacer(1, 0.35 * cm))

    # Tabela 3 — UC08 lado a lado
    story.append(Paragraph('UC08 — Retomar Coleta: Fluxo A x Fluxo B', styles['subsection']))
    story.append(kyly_table(
        [['Passo', 'Fluxo A — via botao "Retomar Pedido"', 'Fluxo B — via bipagem de papeleta'],
         ('1', 'Operador toca "Retomar Pedido" no menu', 'Operador toca "Montar Pedido" no menu'),
         ('2', 'Sistema abre CaixasPendentesScreen', 'Sistema abre AbrirCaixaScreen'),
         ('3', 'Lista caixas em andamento com progresso', 'Operador bipa papeleta de caixa em andamento'),
         ('4', 'Operador toca uma caixa da lista', 'abrirCaixa() captura isRetomada=true e wasMultiSalva'),
         ('5', 'abrirCaixa() carrega itens da caixa', 'Sistema navega para RetomadaCaixaScreen'),
         ('6', 'Sistema navega para RetomadaCaixaScreen', 'Operador ve progresso e toca "Continuar Coleta"'),
         ('7', 'Operador ve progresso e toca "Continuar Coleta"', 'Sistema abre ColetaScreen no proximo item pendente'),
         ('8', 'Sistema abre ColetaScreen no proximo item pendente', '— (mesmo destino)'),
         ],
        col_widths=[1.4 * cm, 8.3 * cm, 7.8 * cm], styles=styles
    ))
    story.append(Spacer(1, 0.35 * cm))

    # Build
    on_page = make_page_callback(doc_name)
    doc = BaseDocTemplate(
        out_path, pagesize=A4,
        leftMargin=1.5 * cm, rightMargin=1.5 * cm,
        topMargin=2 * cm, bottomMargin=2 * cm
    )
    frame = Frame(1.5 * cm, 2 * cm, PAGE_W - 3 * cm, PAGE_H - 3.8 * cm, id='normal')
    tmpl = PageTemplate(id='main', frames=[frame], onPage=on_page)
    doc.addPageTemplates([tmpl])

    # Cover on a temporary canvas
    from reportlab.pdfgen import canvas as _cv
    import io
    buf = io.BytesIO()
    c = _cv.Canvas(buf, pagesize=A4)
    draw_cover(c, 'Diagramas UML',
               'APS - Fundamentos de Sistemas de Informação · UNIFEBE · 2026/1')
    c.save()

    # We build the body first, then prepend the cover
    body_buf = io.BytesIO()
    doc2 = BaseDocTemplate(
        body_buf, pagesize=A4,
        leftMargin=1.5 * cm, rightMargin=1.5 * cm,
        topMargin=2 * cm, bottomMargin=2 * cm
    )
    frame2 = Frame(1.5 * cm, 2 * cm, PAGE_W - 3 * cm, PAGE_H - 3.8 * cm, id='normal')
    tmpl2 = PageTemplate(id='main', frames=[frame2], onPage=on_page)
    doc2.addPageTemplates([tmpl2])
    doc2.build(story)

    _merge_pdfs(buf, body_buf, out_path)
    print(f'  OK: {out_path}')


# ─────────────────────────────────────────────────────────────────────────────
# PDF 2: mer.pdf
# ─────────────────────────────────────────────────────────────────────────────
def gerar_mer(out_path, styles):
    doc_name = 'MER — Kyly Picking App'
    story = []

    # Seção 1
    story += section_header(1, 'Visão Geral', styles)
    story.append(Paragraph(
        'O modelo de dados do sistema Kyly Picking é organizado em três domínios funcionais: '
        '(1) Autenticação e Controle de Turno — entidades Turno, Supervisor, Operador e Sessão; '
        '(2) Estoque e Produto — entidades Produto, Peça, EndereçoEstoque e Estoque; '
        '(3) Picking — entidades Pedido, Caixa, ItemCaixa, Coleta e Divergência. '
        'Distinção importante: Produto é o cadastro do SKU (referência + cor + tamanho), '
        'enquanto Peça é cada instância física do inventário — é o codigo_barras da peça '
        'que o coletor lê para identificar o produto e validar a unicidade (regra "peça única"). '
        'O banco de dados é PostgreSQL hospedado no Supabase, com tipos ENUM nativos para os '
        'campos de estado. O aplicativo mobile Flutter utiliza SQLite local (via sqflite) para '
        'operação offline-first, sincronizando com o backend via API REST.',
        styles['body']
    ))

    # Seção 2
    story += section_header(2, 'Entidades e Atributos', styles)
    col4 = [3.5 * cm, 3.5 * cm, 3.5 * cm, 7 * cm]
    hdr4 = ['Campo', 'Tipo PostgreSQL', 'Restrições', 'Descrição']

    def tabela_entidade(nome, desc, rows):
        items = [Paragraph(nome, styles['subsection'])]
        items.append(Paragraph(desc, styles['body_sm']))
        items.append(kyly_table([hdr4] + list(rows), col_widths=col4, styles=styles))
        items.append(Spacer(1, 0.3 * cm))
        return items

    story += tabela_entidade('turnos', 'Representa os turnos de trabalho do galpão (1º, 2º e 3º turno).', [
        ('id', 'SERIAL', 'PK', 'Identificador único'),
        ('descricao', 'VARCHAR(50)', 'NOT NULL', 'Descrição do turno, ex: "1º Turno"'),
        ('hora_inicio', 'VARCHAR(5)', 'NOT NULL', 'Horário de início no formato HH:MM'),
        ('hora_fim', 'VARCHAR(5)', 'NOT NULL', 'Horário de término no formato HH:MM'),
        ('ativo', 'BOOLEAN', 'NOT NULL DEFAULT TRUE', 'Indica se o turno está ativo. Sendo true ativo e false inativo')
    ])

    story += tabela_entidade('supervisores', 'Supervisores autorizados a liberar o acesso dos operadores em cada turno.', [
        ('id', 'SERIAL', 'PK', 'Identificador único'),
        ('codigo', 'VARCHAR(10)', 'UNIQUE, NOT NULL', 'Código do crachá do supervisor'),
        ('nome', 'VARCHAR(100)', 'NOT NULL', 'Nome completo'),
        ('id_turno', 'INTEGER', 'FK -> turnos.id, NOT NULL', 'Turno associado'),
        ('ativo', 'BOOLEAN', 'NOT NULL DEFAULT TRUE', 'Indica se o supervisor está ativo.')
    ])

    story += tabela_entidade('operadores', 'Colaboradores de expedição que realizam o picking das peças.', [
        ('id', 'SERIAL', 'PK', 'Identificador único'),
        ('cracha', 'VARCHAR(10)', 'UNIQUE, NOT NULL', 'Código do crachá pessoal'),
        ('nome', 'VARCHAR(100)', 'NOT NULL', 'Nome completo do operador'),
        ('ativo', 'BOOLEAN', 'NOT NULL DEFAULT TRUE', 'Indica se o supervisor está ativo.')
    ])

    story += tabela_entidade('sessoes', 'Registro de cada período de trabalho de um operador em um turno.', [
        ('id', 'SERIAL', 'PK', 'Identificador único'),
        ('id_supervisor', 'INTEGER', 'FK -> supervisores.id, NOT NULL', 'Supervisor que autorizou o acesso'),
        ('id_operador', 'INTEGER', 'FK -> operadores.id, NOT NULL', 'Operador da sessão'),
        ('inicio', 'TEXT', 'NOT NULL', 'Timestamp ISO 8601 de início da sessão'),
        ('fim', 'TEXT', 'nullable', 'Timestamp ISO 8601 de fim (null se ainda ativa)'),
    ])

    story += tabela_entidade('produtos', 'Catálogo de produtos (SKUs) identificados por referência, cor e tamanho. Cada produto tem N peças físicas em pecas.', [
        ('id', 'SERIAL', 'PK', 'Identificador único'),
        ('referencia', 'VARCHAR(20)', 'NOT NULL', 'Código de referência, ex: 2000183'),
        ('cor', 'VARCHAR(10)', 'NOT NULL', 'Código de cor, ex: 8532'),
        ('tamanho', 'VARCHAR(10)', 'NOT NULL', 'Tamanho da peça, ex: 4'),
        ('descricao', 'VARCHAR(200)', 'NOT NULL', 'Descrição textual do produto'),
    ])

    story += tabela_entidade('pecas', 'Cada instância física do inventário (uma roupa real com sua etiqueta). É o codigo_barras desta tabela que o coletor lê no fluxo de coleta (POP-EXP-009 item 3).', [
        ('id', 'SERIAL', 'PK', 'Identificador único da peça física'),
        ('id_produto', 'INTEGER', 'FK -> produtos.id, NOT NULL', 'SKU ao qual esta peça pertence'),
        ('codigo_barras', 'VARCHAR(50)', 'UNIQUE, NOT NULL', 'Código primário único lido pelo laser, ex: 2000183-8532-4-0001'),
    ])

    story += tabela_entidade('enderecos_estoque', 'Localizações físicas do galpão onde os produtos são armazenados.', [
        ('id', 'SERIAL', 'PK', 'Identificador único'),
        ('codigo', 'VARCHAR(20)', 'UNIQUE, NOT NULL', 'Código pré-composto exibido na tela, ex: C37.09.6B'),
        ('corredor', 'VARCHAR(10)', 'NOT NULL', 'Andar/corredor/rua do galpão — letra + número, ex: C37'),
        ('secao', 'VARCHAR(5)', 'NOT NULL', 'Seção dentro do corredor, ex: 09'),
        ('posicao_nivel', 'VARCHAR(10)', 'NOT NULL', 'Posição e nível na prateleira, ex: 6B'),
    ])

    story += tabela_entidade('estoque', 'Saldo disponível de cada produto em cada endereço do galpão.', [
        ('id', 'SERIAL', 'PK', 'Identificador único'),
        ('id_produto', 'INTEGER', 'FK -> produtos.id, NOT NULL', 'Produto armazenado'),
        ('id_endereco', 'INTEGER', 'FK -> enderecos_estoque.id, NOT NULL', 'Endereço físico'),
        ('quantidade', 'INTEGER', 'DEFAULT 0, NOT NULL', 'Quantidade disponível no endereço'),
    ])

    story += tabela_entidade('pedidos', 'Pedidos de clientes que originam as ordens de picking.', [
        ('id', 'SERIAL', 'PK', 'Identificador único'),
        ('numero', 'VARCHAR(20)', 'UNIQUE, NOT NULL', 'Número do pedido, ex: PED-2026-001'),
        ('cliente', 'VARCHAR(100)', 'NOT NULL', 'Nome do cliente/lojista'),
        ('data_criacao', 'TEXT', 'NOT NULL', 'Data de criação do pedido (ISO 8601)'),
        ('status', 'VARCHAR(10)', "DEFAULT 'ABERTO', NOT NULL", 'Status do pedido'),
    ])

    story += tabela_entidade('caixas', 'Caixas físicas que serão montadas durante o picking de um pedido.', [
        ('id', 'SERIAL', 'PK', 'Identificador único'),
        ('numero_papeleta', 'VARCHAR(20)', 'UNIQUE, NOT NULL', 'Código da etiqueta da caixa (papeleta)'),
        ('id_pedido', 'INTEGER', 'FK -> pedidos.id, NOT NULL', 'Pedido ao qual pertence'),
        ('tipo', 'VARCHAR(10)', "DEFAULT 'NORMAL', NOT NULL", 'NORMAL ou MULTI (multi-andar)'),
        ('status', 'status_caixa', "DEFAULT 'aguardando', NOT NULL", 'Estado atual da caixa'),
        ('data_inicio', 'TEXT', 'nullable', 'Timestamp ISO 8601 do início do picking (primeira bipagem)'),
        ('data_fim', 'TEXT', 'nullable', 'Timestamp ISO 8601 do encerramento do picking'),
    ])

    story += tabela_entidade('itens_caixa', 'Itens individuais que devem ser coletados em cada caixa.', [
        ('id', 'SERIAL', 'PK', 'Identificador único'),
        ('id_caixa', 'INTEGER', 'FK -> caixas.id, NOT NULL', 'Caixa a que pertence o item'),
        ('id_produto', 'INTEGER', 'FK -> produtos.id, NOT NULL', 'Produto a coletar'),
        ('id_endereco', 'INTEGER', 'FK -> enderecos_estoque.id, NOT NULL', 'Endereço de retirada'),
        ('qtd_planejada', 'INTEGER', 'NOT NULL', 'Quantidade total a coletar'),
        ('qtd_coletada', 'INTEGER', 'DEFAULT 0, NOT NULL', 'Quantidade já coletada'),
        ('status', 'status_item', 'DEFAULT pendente, NOT NULL', 'Estado da coleta do item'),
    ])

    story += tabela_entidade('coletas', 'Registro de cada bipagem realizada durante o picking.', [
        ('id', 'SERIAL', 'PK', 'Identificador único'),
        ('id_item_caixa', 'INTEGER', 'FK -> itens_caixa.id, NOT NULL', 'Item ao qual a bipagem se refere'),
        ('id_sessao', 'INTEGER', 'FK -> sessoes.id, NOT NULL', 'Sessão de trabalho'),
        ('id_produto', 'INTEGER', 'FK -> produtos.id, NOT NULL', 'Produto bipado'),
        ('codigo_barras_peca', 'VARCHAR(50)', 'NOT NULL', 'Código de barras lido pelo scanner'),
        ('data_hora', 'TEXT', 'NOT NULL', 'Timestamp ISO 8601 da bipagem'),
        ('resultado', 'resultado_coleta', 'NOT NULL', 'Classificação: valida, skuInvalida ou duplicada'),
    ])

    story += tabela_entidade('divergencias', 'Registro de peças com defeito descartadas durante o picking.', [
        ('id', 'SERIAL', 'PK', 'Identificador único'),
        ('id_sessao', 'INTEGER', 'FK -> sessoes.id, NOT NULL', 'Sessão em que a divergência foi registrada'),
        ('id_produto', 'INTEGER', 'FK -> produtos.id, nullable', 'Produto com defeito, se identificado'),
        ('codigo_lido', 'VARCHAR(50)', 'nullable', 'Código lido, se disponível'),
        ('motivo', 'motivo_divergencia', 'NOT NULL', 'Motivo do defeito da peça'),
        ('dt_registro', 'TIMESTAMP', 'NOT NULL', 'Timestamp do registro da divergência'),
    ])

    # Seção 3 — Relacionamentos
    story += section_header(3, 'Relacionamentos', styles)
    rel_data = [
        ['Entidade A', 'Cardinalidade', 'Entidade B', 'Chave Estrangeira', 'Descrição'],
        ('Turno', '1 : N', 'Supervisor', 'supervisores.id_turno', 'Um turno possui vários supervisores'),
        ('Supervisor', '1 : N', 'Sessão', 'sessoes.id_supervisor', 'Um supervisor autoriza várias sessões'),
        ('Operador', '1 : N', 'Sessão', 'sessoes.id_operador', 'Um operador participa de várias sessões'),
        ('Pedido', '1 : N', 'Caixa', 'caixas.id_pedido', 'Um pedido é dividido em várias caixas'),
        ('Caixa', '1 : N', 'ItemCaixa', 'itens_caixa.id_caixa', 'Uma caixa contém vários itens'),
        ('Produto', '1 : N', 'Peça', 'pecas.id_produto', 'Um produto (SKU) tem várias peças físicas'),
        ('Produto', '1 : N', 'ItemCaixa', 'itens_caixa.id_produto', 'Um produto aparece em vários itens'),
        ('EndereçoEstoque', '1 : N', 'ItemCaixa', 'itens_caixa.id_endereco', 'Um endereço é origem de vários itens'),
        ('Produto', '1 : N', 'Estoque', 'estoque.id_produto', 'Um produto tem saldo em vários endereços'),
        ('EndereçoEstoque', '1 : N', 'Estoque', 'estoque.id_endereco', 'Um endereço armazena vários produtos'),
        ('ItemCaixa', '1 : N', 'Coleta', 'coletas.id_item_caixa', 'Cada item gera várias bipagens'),
        ('Sessão', '1 : N', 'Coleta', 'coletas.id_sessao', 'Uma sessão registra todas as bipagens'),
        ('Sessão', '1 : N', 'Divergência', 'divergencias.id_sessao', 'Uma sessão pode ter várias divergências'),
        ('Produto', '0..N', 'Divergência', 'divergencias.id_produto', 'Divergência pode ter produto identificado'),
    ]
    story.append(kyly_table(rel_data,
                            col_widths=[3.5 * cm, 2.5 * cm, 3.5 * cm, 4.5 * cm, 3.5 * cm],
                            styles=styles))
    story.append(Spacer(1, 0.4 * cm))

    # Seção 4 — Tipos Enumerados
    story += section_header(4, 'Tipos Enumerados', styles)
    enum_data = [
        ['Tipo ENUM', 'Valores Possíveis', 'Uso no Sistema'],
        ('status_caixa', 'aguardando, emColeta, finalizada, parcial, multiSalva', 'Estado do ciclo de vida de uma caixa de picking'),
        ('status_item', 'pendente, completo, emFalta', 'Estado de coleta de cada item dentro da caixa'),
        ('resultado_coleta', 'valida, skuInvalida, duplicada', 'Classificação de cada bipagem registrada no sistema'),
        ('motivo_divergencia', 'pecaSuja, pecaAmassada, pecaDescasada, pecaSemLeitura, tagErrada', 'Motivo do descarte de peça com defeito para o cestinho'),
    ]
    story.append(kyly_table(enum_data, col_widths=[4 * cm, 6 * cm, 7.5 * cm], styles=styles))

    # Seção 5 — Formato do Endereço de Estoque
    story += section_header(5, 'Formato do Endereço de Estoque', styles)
    story.append(Paragraph(
        'A localização física de uma peça no galpão é composta por quatro campos que, '
        'concatenados, formam um código alfanumérico exibido na tela do coletor. '
        'Este código é exibido em destaque na tela de coleta para guiar o operador.',
        styles['body']
    ))

    story.append(Paragraph('Estrutura do código de endereço', styles['subsection']))
    story.append(kyly_table(
        [['Componente', 'Campo na tabela', 'Exemplo', 'Descrição'],
         ('Corredor', 'enderecos_estoque.corredor', 'C37', 'Andar/corredor/rua do galpão — letra e número juntos'),
         ('Seção', 'enderecos_estoque.secao', '09', 'Seção dentro do corredor'),
         ('Posição e Nível', 'enderecos_estoque.posicao_nivel', '6B', 'Posição e nível na prateleira (número + letra)'),
         ],
        col_widths=[3 * cm, 5 * cm, 2.5 * cm, 7 * cm], styles=styles
    ))
    story.append(Spacer(1, 0.2 * cm))
    story.append(highlight_box(
        'Regra de concatenação: corredor + "." + secao + "." + posicao_nivel. '
        'Exemplo: corredor=C37, secao=09, posicao_nivel=6B → exibido como C37.09.6B. '
        'Um mesmo produto pode estar em múltiplos endereços (relação N:N via tabela estoque).',
        'DICA', styles
    ))
    story.append(Spacer(1, 0.3 * cm))

    _build_with_cover(out_path, story, 'Modelo Entidade-Relacionamento',
                      'APS - Fundamentos de Sistemas de Informação · UNIFEBE · 2026/1',
                      doc_name)
    print(f'  OK: {out_path}')


# ─────────────────────────────────────────────────────────────────────────────
# PDF 3: dicionario-dados.pdf
# ─────────────────────────────────────────────────────────────────────────────
def gerar_dicionario(out_path, styles):
    doc_name = 'Dicionário de Dados — Kyly Picking App'
    story = []
    col6 = [3 * cm, 2.5 * cm, 1.3 * cm, 2 * cm, 2 * cm, 6.7 * cm]
    hdr6 = ['Campo', 'Tipo', 'Nulo', 'Chave', 'Padrão', 'Descrição']

    def sec_tabela(num, nome, desc, rows, nota=None):
        items = list(section_header(num, nome, styles))
        items.append(Paragraph(desc, styles['body']))
        items.append(kyly_table([hdr6] + list(rows), col_widths=col6, styles=styles))
        if nota:
            items.append(Paragraph(nota, styles['body_sm']))
        items.append(Spacer(1, 0.3 * cm))
        return items

    story += sec_tabela(1, 'turnos — Turno',
        'Armazena os turnos de trabalho do galpão. Cada supervisor pertence a um turno '
        'específico, e os operadores são autenticados dentro do contexto desse turno.', [
        ('id', 'SERIAL', 'Não', 'PK', 'auto', 'Identificador único gerado automaticamente'),
        ('descricao', 'VARCHAR(50)', 'Não', '—', '—', 'Descrição do turno, ex: "1º Turno", "2º Turno"'),
        ('hora_inicio', 'VARCHAR(5)', 'Não', '—', '—', 'Horário de início no formato HH:MM, ex: "06:00"'),
        ('hora_fim', 'VARCHAR(5)', 'Não', '—', '—', 'Horário de término no formato HH:MM, ex: "14:00"'),
        ('ativo', 'BOOLEAN', 'Não', '—', 'TRUE', 'Indica se o turno está ativo. Sendo true ativo e false inativo')
    ])

    story += sec_tabela(2, 'supervisores — Supervisor',
        'Registro dos supervisores autorizados a iniciar sessões de picking. O supervisor bipa '
        'seu crachá de turno para liberar o acesso dos operadores.', [
        ('id', 'SERIAL', 'Não', 'PK', 'auto', 'Identificador único'),
        ('codigo', 'VARCHAR(10)', 'Não', 'UNIQUE', '—', 'Código único do crachá do supervisor'),
        ('nome', 'VARCHAR(100)', 'Não', '—', '—', 'Nome completo do supervisor'),
        ('id_turno', 'INTEGER', 'Não', 'FK', '—', 'Turno ao qual o supervisor está vinculado (-> turnos.id)'),
        ('ativo', 'BOOLEAN', 'Não', '—', 'TRUE', 'Indica se o supervisor está ativo')
    ])

    story += sec_tabela(3, 'operadores — Operador',
        'Colaboradores de expedição que realizam o picking físico das peças no galpão.', [
        ('id', 'SERIAL', 'Não', 'PK', 'auto', 'Identificador único'),
        ('cracha', 'VARCHAR(10)', 'Não', 'UNIQUE', '—', 'Código único do crachá pessoal do operador'),
        ('nome', 'VARCHAR(100)', 'Não', '—', '—', 'Nome completo do operador'),
        ('ativo', 'BOOLEAN', 'Não', '—', 'TRUE', 'Indica se o operador está ativo')
    ])

    story += sec_tabela(4, 'sessoes — Sessão',
        'Cada vez que um operador realiza login, uma nova sessão é criada. A sessão vincula '
        'operador e supervisor e agrupa todas as coletas e divergências daquele período.', [
        ('id', 'SERIAL', 'Não', 'PK', 'auto', 'Identificador único'),
        ('id_supervisor', 'INTEGER', 'Não', 'FK', '—', 'Supervisor que autorizou esta sessão (-> supervisores.id)'),
        ('id_operador', 'INTEGER', 'Não', 'FK', '—', 'Operador trabalhando nesta sessão (-> operadores.id)'),
        ('inicio', 'TEXT', 'Não', '—', '—', 'Timestamp ISO 8601 de início da sessão'),
        ('fim', 'TEXT', 'Sim', '—', 'NULL', 'Timestamp ISO 8601 de encerramento; nulo se ainda ativa'),
    ])

    story += sec_tabela(5, 'produtos — Produto',
        'Catálogo de produtos (SKUs) do sistema. Cada combinação de referência + cor + tamanho '
        'é um produto único. Não é este registro que o coletor lê — o coletor lê o código de barras '
        'de cada peça física (ver tabela 6 — pecas).', [
        ('id', 'SERIAL', 'Não', 'PK', 'auto', 'Identificador único'),
        ('referencia', 'VARCHAR(20)', 'Não', '—', '—', 'Código de referência do produto, ex: 2000183'),
        ('cor', 'VARCHAR(10)', 'Não', '—', '—', 'Código de cor, ex: 8532'),
        ('tamanho', 'VARCHAR(10)', 'Não', '—', '—', 'Tamanho da peça, ex: 4, PP, P, M, G'),
        ('descricao', 'VARCHAR(200)', 'Não', '—', '—', 'Descrição textual do produto'),
    ])

    story += sec_tabela(6, 'pecas — Peça',
        'Cada registro representa uma peça física individual no armazém (uma roupa real com sua etiqueta). '
        'É o codigo_barras desta tabela que o coletor lê (POP-EXP-009 item 3). A mesma peça não'
        'pode ser bipada duas vezes, nem no mesmo pedido nem em outro.', [
        ('id', 'SERIAL', 'Não', 'PK', 'auto', 'Identificador único da peça física'),
        ('id_produto', 'INTEGER', 'Não', 'FK', '—', 'SKU ao qual esta peça pertence (-> produtos.id)'),
        ('codigo_barras', 'VARCHAR(50)', 'Não', 'UK', '—', 'Código primário único lido pelo laser, ex: 2000183-8532-4-0001'),
    ])

    story += sec_tabela(7, 'enderecos_estoque — EndereçoEstoque',
        'Localização física de armazenamento no galpão. O código pré-composto é formado '
        'por 3 campos: corredor + "." + secao + "." + posicao_nivel.', [
        ('id', 'SERIAL', 'Não', 'PK', 'auto', 'Identificador único'),
        ('codigo', 'VARCHAR(20)', 'Não', 'UK', '—', 'Código pré-composto exibido na tela do coletor, ex: C37.09.6B'),
        ('corredor', 'VARCHAR(10)', 'Não', '—', '—', 'Andar/corredor/rua do galpão — letra + número, ex: C37'),
        ('secao', 'VARCHAR(5)', 'Não', '—', '—', 'Seção dentro do corredor, ex: 09'),
        ('posicao_nivel', 'VARCHAR(10)', 'Não', '—', '—', 'Posição e nível na prateleira, ex: 6B'),
    ], nota="Regra: corredor + '.' + secao + '.' + posicao_nivel = codigo. "
            "Exemplo: corredor=C37, secao=09, posicao_nivel=6B → C37.09.6B")

    story += sec_tabela(8, 'estoque — Estoque',
        'Saldo de cada produto em cada endereço. A quantidade é decrementada conforme as '
        'coletas são realizadas.', [
        ('id', 'SERIAL', 'Não', 'PK', 'auto', 'Identificador único'),
        ('id_produto', 'INTEGER', 'Não', 'FK', '—', 'Produto cujo saldo está sendo controlado (-> produtos.id)'),
        ('id_endereco', 'INTEGER', 'Não', 'FK', '—', 'Endereço onde o produto está armazenado (-> enderecos_estoque.id)'),
        ('quantidade', 'INTEGER', 'Não', '—', '0', 'Quantidade atual disponível no endereço'),
    ])

    story += sec_tabela(9, 'pedidos — Pedido',
        'Pedidos de clientes que geram as ordens de picking. Cada pedido é subdividido em '
        'caixas para montagem.', [
        ('id', 'SERIAL', 'Não', 'PK', 'auto', 'Identificador único'),
        ('numero', 'VARCHAR(20)', 'Não', 'UNIQUE', '—', 'Número único do pedido, ex: PED-2026-001'),
        ('cliente', 'VARCHAR(100)', 'Não', '—', '—', 'Nome do cliente ou lojista'),
        ('data_criacao', 'TEXT', 'Não', '—', '—', 'Data de criação do pedido (ISO 8601)'),
        ('status', 'VARCHAR(10)', 'Não', '—', "'ABERTO'", 'Status do pedido no fluxo de expedição'),
    ])

    story += sec_tabela(10, 'caixas — Caixa',
        'Caixas físicas que serão montadas durante o picking. Uma caixa pertence a um pedido '
        'e contém vários itens a coletar.', [
        ('id', 'SERIAL', 'Não', 'PK', 'auto', 'Identificador único'),
        ('numero_papeleta', 'VARCHAR(20)', 'Não', 'UNIQUE', '—', 'Código da etiqueta impressa na caixa física (papeleta)'),
        ('id_pedido', 'INTEGER', 'Não', 'FK', '—', 'Pedido ao qual a caixa pertence (-> pedidos.id)'),
        ('tipo', 'VARCHAR(10)', 'Não', '—', "'NORMAL'", 'Tipo: NORMAL ou MULTI (coleta multi-andar)'),
        ('status', 'status_caixa', 'Não', '—', "'aguardando'", 'Estado atual: aguardando, emColeta, finalizada, parcial, multiSalva'),
        ('data_inicio', 'TEXT', 'Sim', '—', 'NULL', 'Timestamp ISO 8601 da primeira bipagem (início do picking)'),
        ('data_fim', 'TEXT', 'Sim', '—', 'NULL', 'Timestamp ISO 8601 do encerramento da coleta'),
    ])

    story.append(Paragraph('Valores do tipo enum: status_caixa', styles['subsection']))
    story.append(kyly_table(
        [['Valor', 'Descrição'],
         ('aguardando', 'Caixa cadastrada no sistema, ainda não aberta para picking'),
         ('emColeta', 'Papeleta bipada; picking em andamento — estado principal durante a operação'),
         ('finalizada', 'Todas as peças coletadas com sucesso; caixa destinada à expedição'),
         ('parcial', 'Encerrada com um ou mais itens em falta por desabastecimento'),
         ('multiSalva', 'Progresso salvo para retomada em outro andar do galpão'),
         ],
        col_widths=[3.5 * cm, 14 * cm], styles=styles
    ))
    story.append(Spacer(1, 0.3 * cm))

    story += sec_tabela(11, 'itens_caixa — ItemCaixa',
        'Cada item representa um produto específico que deve ser coletado em um endereço '
        'específico para completar uma caixa.', [
        ('id', 'SERIAL', 'Não', 'PK', 'auto', 'Identificador único'),
        ('id_caixa', 'INTEGER', 'Não', 'FK', '—', 'Caixa a que pertence este item (-> caixas.id)'),
        ('id_produto', 'INTEGER', 'Não', 'FK', '—', 'Produto que deve ser coletado (-> produtos.id)'),
        ('id_endereco', 'INTEGER', 'Não', 'FK', '—', 'Endereço de retirada da peça (-> enderecos_estoque.id)'),
        ('qtd_planejada', 'INTEGER', 'Não', '—', '—', 'Quantidade total que deve ser coletada'),
        ('qtd_coletada', 'INTEGER', 'Não', '—', '0', 'Quantidade já coletada até o momento'),
        ('status', 'status_item', 'Não', '—', 'pendente', 'Estado: pendente, completo, emFalta'),
    ])

    story.append(Paragraph('Valores do tipo enum: status_item', styles['subsection']))
    story.append(kyly_table(
        [['Valor', 'Descrição'],
         ('pendente', 'Coleta ainda não iniciada ou em progresso (qtd_coletada < qtd_planejada)'),
         ('completo', 'qtd_coletada == qtd_planejada; sistema avança automaticamente para o próximo endereço'),
         ('emFalta', 'Operador acionou "Retirar Item em Falta"; SKU pulada por desabastecimento no endereço'),
         ],
        col_widths=[3.5 * cm, 14 * cm], styles=styles
    ))
    story.append(Spacer(1, 0.3 * cm))

    story += sec_tabela(12, 'coletas — Coleta',
        'Registro granular de cada bipagem realizada pelo operador. Permite auditoria completa '
        'do processo de picking.', [
        ('id', 'SERIAL', 'Não', 'PK', 'auto', 'Identificador único'),
        ('id_item_caixa', 'INTEGER', 'Não', 'FK', '—', 'Item ao qual esta bipagem se refere (-> itens_caixa.id)'),
        ('id_sessao', 'INTEGER', 'Não', 'FK', '—', 'Sessão em que a bipagem ocorreu (-> sessoes.id)'),
        ('id_produto', 'INTEGER', 'Não', 'FK', '—', 'Produto bipado (-> produtos.id)'),
        ('codigo_barras_peca', 'VARCHAR(50)', 'Não', '—', '—', 'Código de barras lido pelo scanner'),
        ('data_hora', 'TEXT', 'Não', '—', '—', 'Timestamp ISO 8601 da bipagem'),
        ('resultado', 'resultado_coleta', 'Não', '—', '—', 'Resultado: valida, skuInvalida ou duplicada'),
    ])

    story.append(Paragraph('Valores do tipo enum: resultado_coleta', styles['subsection']))
    story.append(kyly_table(
        [['Valor', 'Descrição'],
         ('valida', 'Peça pertence à SKU esperada; aceita e contabilizada em qtd_coletada'),
         ('skuInvalida', 'SKU lida não pertence à caixa aberta; exibe "SKU não pertence à caixa" — não incrementa contador'),
         ('duplicada', 'Peça bipada além da cota do item (saldo esgotado); exibe "Peça sem saldo" — não incrementa contador'),
         ],
        col_widths=[3.5 * cm, 14 * cm], styles=styles
    ))
    story.append(Spacer(1, 0.3 * cm))

    story += sec_tabela(13, 'divergencias — Divergência',
        'Registro de peças descartadas por defeito durante o picking. Alimenta o processo de '
        'controle de qualidade.', [
        ('id', 'SERIAL', 'Não', 'PK', 'auto', 'Identificador único'),
        ('id_sessao', 'INTEGER', 'Não', 'FK', '—', 'Sessão em que a divergência foi registrada (-> sessoes.id)'),
        ('id_produto', 'INTEGER', 'Sim', 'FK', 'NULL', 'Produto com defeito, se identificado pelo operador (-> produtos.id)'),
        ('codigo_lido', 'VARCHAR(50)', 'Sim', '—', 'NULL', 'Código lido do produto, se disponível'),
        ('motivo', 'motivo_diverg.', 'Não', '—', '—', 'Motivo: pecaSuja, pecaAmassada, pecaDescasada, pecaSemLeitura, tagErrada'),
        ('dt_registro', 'TEXT', 'Não', '—', '—', 'Timestamp ISO 8601 do registro da divergência'),
    ])

    story.append(Paragraph('Valores do tipo enum: motivo_divergencia', styles['subsection']))
    story.append(kyly_table(
        [['Valor', 'Descrição (conforme POP-EXP-009 item 4)'],
         ('pecaSuja', 'Peça com sujeira ou mancha que compromete a qualidade para o cliente'),
         ('pecaAmassada', 'Peça com dobras, amassados ou deformações na embalagem ou tecido'),
         ('pecaDescasada', 'Peça com descascamento, rasgo ou fio puxado visível'),
         ('pecaSemLeitura', 'Etiqueta ilegível ou ausente; código de barras não pode ser lido pelo laser'),
         ('tagErrada', 'Etiqueta de produto diferente colada na peça (erro de etiquetagem)'),
         ],
        col_widths=[4 * cm, 13.5 * cm], styles=styles
    ))
    story.append(Spacer(1, 0.3 * cm))

    # Seção 14 — Índice de Chaves Estrangeiras
    story += section_header(14, 'Índice de Chaves Estrangeiras', styles)
    fk_data = [
        ['Tabela / Campo FK', 'Referência', 'Política', 'Descrição'],
        ('supervisores.id_turno', 'turnos.id', 'RESTRICT', 'Impede exclusão de turno com supervisores vinculados'),
        ('sessoes.id_supervisor', 'supervisores.id', 'RESTRICT', 'Impede exclusão de supervisor com sessões registradas'),
        ('sessoes.id_operador', 'operadores.id', 'RESTRICT', 'Impede exclusão de operador com sessões registradas'),
        ('caixas.id_pedido', 'pedidos.id', 'RESTRICT', 'Impede exclusão de pedido com caixas vinculadas'),
        ('itens_caixa.id_caixa', 'caixas.id', 'CASCADE', 'Exclui itens ao excluir a caixa'),
        ('itens_caixa.id_produto', 'produtos.id', 'RESTRICT', 'Impede exclusão de produto presente em itens'),
        ('itens_caixa.id_endereco', 'enderecos_estoque.id', 'RESTRICT', 'Impede exclusão de endereço em uso por itens'),
        ('pecas.id_produto', 'produtos.id', 'RESTRICT', 'Impede exclusão de produto com peças físicas cadastradas'),
        ('estoque.id_produto', 'produtos.id', 'CASCADE', 'Remove saldo ao excluir produto'),
        ('estoque.id_endereco', 'enderecos_estoque.id', 'CASCADE', 'Remove saldo ao excluir endereço'),
        ('coletas.id_item_caixa', 'itens_caixa.id', 'CASCADE', 'Remove coletas ao excluir o item'),
        ('coletas.id_sessao', 'sessoes.id', 'RESTRICT', 'Impede exclusão de sessão com coletas registradas'),
        ('divergencias.id_sessao', 'sessoes.id', 'RESTRICT', 'Impede exclusão de sessão com divergências'),
        ('divergencias.id_produto', 'produtos.id', 'SET NULL', 'Mantém divergência mesmo se produto for excluído'),
    ]
    story.append(kyly_table(fk_data,
                            col_widths=[5 * cm, 4 * cm, 2.5 * cm, 6 * cm],
                            styles=styles))

    _build_with_cover(out_path, story, 'Dicionário de Dados',
                      'APS - Fundamentos de Sistemas de Informação · UNIFEBE · 2026/1',
                      doc_name)
    print(f'  OK: {out_path}')


# ─────────────────────────────────────────────────────────────────────────────
# PDF 4: manual-usuario.pdf
# ─────────────────────────────────────────────────────────────────────────────
def gerar_manual(out_path, styles):
    doc_name = 'Manual do Usuário — Kyly Picking App'
    story = []

    def passos_tabela(rows):
        return kyly_table(
            [['#', 'Passo']] + list(rows),
            col_widths=[1 * cm, 16.5 * cm],
            stripe=True, styles=styles
        )

    # Seção 1
    story += section_header(1, 'Introdução', styles)
    story.append(Paragraph(
        'O Kyly Picking App é a ferramenta digital utilizada pelos operadores de expedição '
        'para realizar o processo de picking — a coleta de peças nos endereços do galpão '
        'para montagem de pedidos.',
        styles['body']
    ))

    story.append(Paragraph('O que você vai encontrar neste manual:', styles['subsection']))
    for item in [
        '- Como fazer login no início do turno',
        '- Como montar um pedido (picking de peças)',
        '- Como tratar situações especiais (peça em falta, peça com defeito, outros endereços)',
        '- Como encerrar o picking de uma caixa',
        '- Como o app funciona sem internet',
    ]:
        story.append(Paragraph(item, styles['body']))

    story.append(Paragraph('Sobre o equipamento:', styles['subsection']))
    story.append(Paragraph(
        'O app roda no coletor Datalogic Memor 11. O leitor laser é ativado automaticamente '
        'nas telas de bipagem — basta apontar o coletor para o código de barras. Não é '
        'necessário pressionar nenhum botão para acionar o laser.',
        styles['body']
    ))

    # Seção 2
    story += section_header(2, 'Início do Turno — Login', styles)

    story.append(Paragraph('2.1 Login do Supervisor', styles['subsection']))
    story.append(Paragraph(
        'Ao ligar o coletor, a tela de login do supervisor aparece automaticamente.',
        styles['body']
    ))
    story.append(passos_tabela([
        ('1.', 'Aguarde o indicador "Laser ativo" aparecer na tela'),
        ('2.', 'Aponte o coletor para o crachá de código do turno'),
        ('3.', 'O leitor lê automaticamente — não é necessário pressionar nada'),
        ('4.', 'Se o código for válido, o app avança para o login do operador'),
    ]))
    story.append(Spacer(1, 0.2 * cm))
    story.append(highlight_box(
        'Cada turno tem um código diferente: 1°, 2° e 3° turno. Certifique-se de usar o '
        'crachá do turno correto.',
        'DICA', styles
    ))
    story.append(Spacer(1, 0.2 * cm))
    story.append(highlight_box(
        'Se a leitura falhar 3 vezes, verifique se o crachá está limpo e sem dobras. '
        'Contate o supervisor pessoalmente se o problema persistir.',
        'ATENCAO', styles
    ))
    story.append(Spacer(1, 0.3 * cm))

    story.append(Paragraph('2.2 Login do Operador', styles['subsection']))
    story.append(Paragraph(
        'Após o login do supervisor, o app exibe o turno ativo e solicita o crachá pessoal '
        'do operador.',
        styles['body']
    ))
    story.append(passos_tabela([
        ('1.', 'Confirme que o turno exibido está correto (ex: "1° TURNO - 18/05/2026")'),
        ('2.', 'Aponte o coletor para o seu crachá pessoal'),
        ('3.', 'O leitor lê automaticamente'),
        ('4.', 'O app exibe o Menu Principal com seu nome'),
    ]))
    story.append(Spacer(1, 0.2 * cm))
    story.append(Paragraph(
        'Se precisar trocar o supervisor: toque em "Trocar supervisor" para voltar à tela anterior.',
        styles['body']
    ))

    # Seção 3
    story += section_header(3, 'Menu Principal', styles)
    story.append(Paragraph(
        'Após o login, o Menu Principal exibe seu nome e turno ativo, estatísticas do dia '
        '(peças coletadas, caixas finalizadas) e os módulos disponíveis.',
        styles['body']
    ))
    story.append(Paragraph(
        'Para o picking, toque em "Montar Pedido" (opção 1, sempre destacada em preto). '
        'Os demais módulos (Conferência, Tag Especial, Endereço Emb.) aparecem em cinza se '
        'não estiverem habilitados para você.',
        styles['body']
    ))
    story.append(Paragraph(
        'Para encerrar o turno: toque em "Sair" no rodapé da tela.',
        styles['body']
    ))

    # Seção 4
    story += section_header(4, 'Montar Pedido — Picking', styles)

    story.append(Paragraph('4.1 Abrir Caixa (Bipagem da Papeleta)', styles['subsection']))
    story.append(passos_tabela([
        ('1.', 'Pegue a caixa do carrinho'),
        ('2.', 'Na tela "Montar Pedido", aponte o coletor para a papeleta impressa na caixa'),
        ('3.', 'O app carrega automaticamente a lista de peças a coletar'),
        ('4.', 'O picking começa!'),
    ]))
    story.append(Spacer(1, 0.2 * cm))
    story.append(highlight_box(
        'Você pode trabalhar com até 2 caixas por carrinho. Bipe a papeleta de cada caixa separadamente.',
        'DICA', styles
    ))
    story.append(Spacer(1, 0.2 * cm))
    story.append(highlight_box(
        'Nunca bipe a papeleta de uma caixa que já está sendo coletada por outro operador.',
        'ATENCAO', styles
    ))
    story.append(Spacer(1, 0.3 * cm))

    story.append(Paragraph('4.2 Tela de Coleta de Peça', styles['subsection']))
    story.append(kyly_table(
        [['Informação', 'O que significa'],
         ('Endereço (ex: C37.09.6B)', 'Onde a peça está no galpão: corredor C37, seção 09, posição e nível 6B'),
         ('Referência (ex: 2000183)', 'Código do produto'),
         ('Cor (ex: 8532)', 'Código da cor da peça'),
         ('Tamanho (ex: 4)', 'Tamanho da peça'),
         ('Contador (ex: 0/2)', 'Peças já coletadas / total necessário'),
         ('Barra de progresso', 'Progresso geral da caixa'),
         ],
        col_widths=[5 * cm, 12.5 * cm],
        styles=styles
    ))
    story.append(Spacer(1, 0.3 * cm))

    story.append(Paragraph('4.3 Bipar uma Peça', styles['subsection']))
    story.append(passos_tabela([
        ('1.', 'Vá até o endereço indicado na tela'),
        ('2.', 'Retire a peça correta (referência + cor + tamanho)'),
        ('3.', 'Aponte o coletor para o código de barras da etiqueta da peça'),
        ('4.', 'O app dá o feedback automaticamente via som e vibração:'),
    ]))
    story.append(Spacer(1, 0.2 * cm))
    story.append(kyly_table(
        [['Resultado', 'O que aparece na tela', 'Som', 'O que fazer'],
         ('Peça válida, SKU incompleta', 'Contador amarelo atualiza (ex: 1/2 → 2/2)', '1 bipe curto', 'Continue bipando as peças restantes'),
         ('Última peça — SKU completa', 'Contador fecha (ex: 2/2) e próximo endereço carrega', '2 bipes', 'Vá ao próximo endereço indicado'),
         ('SKU não pertence à caixa', 'Tela vermelha "SKU não pertence à caixa"', 'Bipe 2s contínuo', 'Toque em "Entendi · Continuar" e bipe a peça correta'),
         ('Peça sem saldo (duplicada)', 'Tela vermelha "Peça sem saldo"', 'Bipe 2s contínuo', 'Toque em "Entendi · Continuar" e veja seção 5.2'),
         ],
        col_widths=[4 * cm, 5 * cm, 2 * cm, 6.5 * cm],
        styles=styles
    ))

    # Seção 5
    story += section_header(5, 'Situações Especiais', styles)

    story.append(Paragraph('5.1 Peça com Defeito — Cestinho', styles['subsection']))
    story.append(Paragraph('Se você encontrar uma peça com defeito:', styles['body']))
    story.append(passos_tabela([
        ('1.', 'Na tela de coleta, toque em "Peça com defeito — cestinho" (botão vermelho)'),
        ('2.', 'Selecione o motivo do defeito: Peça suja | Peça amassada | Peça descasada | Tag errada | Peça sem leitura'),
        ('3.', 'Toque em "Confirmar - Enviar ao cestinho"'),
        ('4.', 'Leve a peça fisicamente ao cestinho de divergências'),
        ('5.', 'O app volta à tela de coleta — a peça será tratada pelo supervisor'),
    ]))
    story.append(Spacer(1, 0.2 * cm))
    story.append(highlight_box(
        'Sempre registre o defeito antes de colocar a peça no cestinho. Isso garante '
        'rastreabilidade para o controle de qualidade.',
        'DICA', styles
    ))
    story.append(Spacer(1, 0.3 * cm))

    story.append(Paragraph('5.2 Retirar Item em Falta', styles['subsection']))
    story.append(Paragraph('Se não houver peças no endereço indicado:', styles['body']))
    story.append(passos_tabela([
        ('1.', 'Toque em "Retirar item em falta" (botão laranja)'),
        ('2.', 'O app verifica automaticamente outros endereços com saldo para essa SKU:'),
        ('2a.', 'Se existirem endereços alternativos → exibe a lista (ver seção 5.3)'),
        ('2b.', 'Se não existirem alternativas → exibe diretamente o modal de confirmação'),
        ('3.', 'No modal de confirmação, toque em "Confirmar" para marcar o item como em falta e prosseguir'),
    ]))
    story.append(Spacer(1, 0.2 * cm))
    story.append(highlight_box(
        'Itens marcados como "em falta" deixam a caixa com status Parcial ao final. '
        'Avise o supervisor para reposição.',
        'ATENCAO', styles
    ))
    story.append(Spacer(1, 0.3 * cm))

    story.append(Paragraph('5.3 Consultar Outros Endereços', styles['subsection']))
    story.append(Paragraph(
        'Se você escolheu "Ver endereços" (seção 5.2), o app exibe uma lista de outros locais '
        'do galpão onde a mesma peça está disponível, com o endereço e a quantidade disponível.',
        styles['body']
    ))
    story.append(passos_tabela([
        ('1.', 'Escolha um endereço com saldo suficiente'),
        ('2.', 'Toque em "Ir" ao lado do endereço'),
        ('3.', 'Vá até o novo endereço e colete a peça normalmente'),
        ('4.', 'Se nenhum endereço tiver saldo, toque em "Marcar em falta mesmo assim"'),
    ]))

    # Seção 6
    story += section_header(6, 'Encerramento da Caixa', styles)

    story.append(Paragraph('6.1 Caixa Finalizada (100% coletada)', styles['subsection']))
    story.append(highlight_box(
        'Tela verde "Caixa finalizada!" com som exclusivo. O app exibe o total coletado: ex "CX06772401 · 16/16".',
        'SUCESSO', styles
    ))
    story.append(Spacer(1, 0.2 * cm))
    story.append(passos_tabela([
        ('1.', 'Feche a caixa fisicamente e bipe a papeleta (instrução exibida na tela)'),
        ('2.', 'Toque em "Confirmar fechamento" para voltar ao menu'),
        ('3.', 'Leve a caixa para o local demarcado de expedição'),
    ]))
    story.append(Spacer(1, 0.3 * cm))

    story.append(Paragraph('6.2 Caixa Parcial (itens em falta)', styles['subsection']))
    story.append(highlight_box(
        'Tela laranja "Caixa com picking parcial" exibe quantas peças faltaram (ex: "13/16 - 3 em falta").',
        'ATENCAO', styles
    ))
    story.append(Spacer(1, 0.2 * cm))
    story.append(passos_tabela([
        ('1.', 'Coloque a caixa nas prateleiras de Caixas Abertas'),
        ('2.', 'Avise o supervisor sobre os itens em falta para reposição posterior'),
    ]))
    story.append(Spacer(1, 0.3 * cm))

    story.append(Paragraph('6.3 Caixa Multi (coleta em mais de um andar)', styles['subsection']))
    story.append(Paragraph(
        'A tela roxa "Caixa salva como Multi" aparece quando a caixa precisa continuar em outro '
        'andar. O app salva o progresso automaticamente.',
        styles['body']
    ))
    story.append(passos_tabela([
        ('1.', 'Destine a caixa para o local de Caixas Multi'),
        ('2.', 'No próximo turno ou ao chegar no outro andar, bipe novamente a papeleta para retomar'),
    ]))

    # Seção 7
    story += section_header(7, 'Retomar uma Caixa (Reabertura)', styles)
    story.append(Paragraph(
        'Uma caixa pode ser retomada quando estava com status emColeta (interrompida) '
        'ou multiSalva (salva para outro andar). Basta bipar a papeleta novamente.',
        styles['body']
    ))
    story.append(passos_tabela([
        ('1.', 'No menu principal, toque em "Montar Pedido"'),
        ('2.', 'Bipe a papeleta da caixa a retomar'),
        ('3.', 'O app carrega automaticamente a tela de coleta no primeiro item ainda pendente'),
        ('4.', 'Continue coletando normalmente — itens já concluídos são pulados automaticamente'),
    ]))
    story.append(Spacer(1, 0.2 * cm))
    story.append(highlight_box(
        'Não há tela de confirmação de retomada — o app abre direto no ponto onde a coleta parou. '
        'Caixas com status finalizada não podem ser reabertas.',
        'DICA', styles
    ))

    # Seção 8
    story += section_header(8, 'Modo Offline', styles)
    story.append(Paragraph(
        'O app foi projetado para funcionar sem conexão. Ao perder o Wi-Fi do galpão, '
        'o picking continua normalmente sem qualquer interrupção — não há tela de erro nem '
        'necessidade de nenhuma ação do operador.',
        styles['body']
    ))
    story.append(kyly_table(
        [['O que acontece', 'Detalhe'],
         ('Picking', 'Continua funcionando normalmente — a coleta nunca é interrompida'),
         ('Armazenamento', 'Cada bipagem é salva localmente no dispositivo em tempo real'),
         ('Banner no menu', 'Ao voltar ao menu, aparece "Sem conexão · X registros pendentes"'),
         ('Sincronização', 'Ao reconectar, todos os registros são enviados automaticamente ao servidor'),
         ('Sincronização manual', 'No menu, toque no banner "X registros pendentes · Toque para sincronizar"'),
         ],
        col_widths=[4 * cm, 13.5 * cm],
        styles=styles
    ))
    story.append(Spacer(1, 0.2 * cm))
    story.append(highlight_box(
        'A reconexão e sincronização são automáticas — o app monitora continuamente a rede. '
        'Normalmente não é necessário nenhuma ação do operador.',
        'DICA', styles
    ))
    story.append(Spacer(1, 0.2 * cm))
    story.append(highlight_box(
        'Não reinicie o coletor com registros pendentes. Os dados ficam salvos no dispositivo '
        'e serão enviados assim que a conexão for restaurada.',
        'ATENCAO', styles
    ))

    # Seção 9
    story += section_header(9, 'Erros Comuns e Soluções', styles)
    erros_data = [
        ['Situação', 'Causa Provável', 'O que fazer'],
        ('Laser não aciona', 'Tela não está em modo de bipagem', 'Verifique se a tela mostra "Laser ativo"'),
        ('"Supervisor não encontrado"', 'Código de turno inválido ou crachá danificado', 'Tente novamente; se persistir, chame o supervisor'),
        ('"Operador não encontrado"', 'Crachá não cadastrado no sistema', 'Informe ao supervisor para cadastro'),
        ('"Papeleta não encontrada"', 'Código lido não existe no sistema ou papeleta ilegível', 'Limpe a papeleta; confirme o código manualmente; chame o supervisor se persistir'),
        ('"SKU não pertence à caixa"', 'Peça errada bipada', 'Devolva a peça ao endereço e bipe a peça correta'),
        ('"Peça sem saldo"', 'Peça já registrada neste ou em outro pedido', 'Procure outro endereço (seção 5.3) ou marque em falta'),
        ('App travado/lento', 'Muitas ações em fila offline', 'Aguarde reconexão; não reinicie'),
        ('Tela apagando sozinha', 'Protetor de tela ativo', 'Toque na tela para reativar'),
    ]
    story.append(kyly_table(erros_data, col_widths=[5 * cm, 5.5 * cm, 7 * cm], styles=styles))

    # Seção 10
    story += section_header(10, 'Glossário', styles)
    gloss_data = [
        ['Termo', 'Significado'],
        ('Picking', 'Processo de coleta de peças nos endereços do galpão para montagem de pedidos'),
        ('SKU', 'Combinação de Referência + Cor + Tamanho que identifica unicamente uma peça'),
        ('Papeleta', 'Etiqueta com código de barras colada na caixa, usada para identificá-la no sistema'),
        ('Endereço', 'Localização física no galpão, ex: C37.09.6B = Corredor C, Módulo 37, Nível 09, Posição 6B'),
        ('Caixa Parcial', 'Caixa em que nem todos os itens puderam ser coletados por falta de estoque'),
        ('Caixa Multi', 'Caixa cujo picking foi iniciado em um andar e precisa continuar em outro'),
        ('Cestinho de divergências', 'Local físico para onde vão as peças com defeito registradas pelo app'),
        ('WMS', 'Warehouse Management System — sistema central de gestão do galpão'),
        ('Sessão', 'Período de trabalho entre o login e o logout do operador'),
        ('Bipagem', 'Ato de escanear o código de barras de uma peça com o laser do coletor'),
    ]
    story.append(kyly_table(gloss_data, col_widths=[4.5 * cm, 13 * cm], styles=styles))
    story.append(Spacer(1, 0.4 * cm))

    story.append(Paragraph('<b>Suporte</b>', styles['body']))
    story.append(Paragraph(
        'Em caso de problemas, contate: Supervisor do turno (primeiro contato) | '
        'TI do galpão: ______ | Em caso de perda de dados: NÃO reinicie o coletor; '
        'acione o supervisor imediatamente.',
        styles['body']
    ))

    _build_with_cover(out_path, story,
                      'Manual do Usuário',
                      'Kyly Picking App · Datalogic Memor 11 · Maio 2026',
                      doc_name)
    print(f'  OK: {out_path}')


# ─────────────────────────────────────────────────────────────────────────────
# PDF 5: infraestrutura.pdf
# ─────────────────────────────────────────────────────────────────────────────
def gerar_infraestrutura(out_path, styles):
    doc_name = 'Documentação de Infraestrutura v2.0 — Kyly Picking'

    BLUE_PROD  = HexColor('#dbeafe')
    BLUE_TEXT  = HexColor('#1e40af')
    GREEN_BG   = HexColor('#f0fdf4')
    GREEN_TEXT = HexColor('#15803d')
    PURPLE_BG  = HexColor('#faf5ff')
    PURPLE_BD  = HexColor('#c4b5fd')
    STEP_DONE  = HexColor('#00a86b')
    STEP_FUTURE = HexColor('#0066ff')

    story = []

    # ── Seção 1: Visão Geral ─────────────────────────────────────────────────
    story += section_header(1, 'Visão Geral — Duas Fases de Implantação', styles)
    story.append(Paragraph(
        'O projeto foi desenvolvido em duas camadas arquiteturais. O <b>MVP academico</b> demonstra o '
        'fluxo completo de picking de forma funcional e portavel, com sincronizacao real em nuvem '
        'implementada. A <b>fase de producao</b> define o passo final: substituir smartphones por '
        'coletores industriais Datalogic no CD da Kyly — sem nenhuma mudanca no app ou backend.',
        styles['body']
    ))
    story.append(Paragraph(
        'O backend FastAPI foi deployado no Vercel e conectado ao Supabase PostgreSQL durante o '
        'desenvolvimento do projeto. O SyncService do app envia coletas reais via POST /sync/batch '
        'e o dashboard ao vivo em /dashboard exibe KPIs, timeline e produtividade em tempo real.',
        styles['body']
    ))
    story.append(Spacer(1, 0.3 * cm))

    # Tabela comparativa das fases
    story.append(Paragraph('Comparativo das Fases', styles['subsection']))
    story.append(kyly_table(
        [
            ['Aspecto', 'MVP + Backend (Atual)', 'Com Datalogic (Producao)'],
            ('Dispositivo', 'Qualquer smartphone Android 8+', 'Datalogic Memor 11 / Skorpio X5'),
            ('Banco de dados', 'SQLite local + PostgreSQL Supabase', 'Idem — SQLite cache + Supabase central'),
            ('Backend', 'FastAPI no Vercel (kyly-picking-backend)', 'Idem — mesmo backend, sem mudancas'),
            ('Leitura de codigo', 'Camera do dispositivo ou teclado', 'Scanner laser/imager integrado (KeyEvent)'),
            ('Distribuicao APK', 'ADB ou instalacao direta', 'MDM (SOTI / Workspace ONE) ou ADB frota'),
            ('Sync de dados', 'POST /sync/batch — ativo e testado', 'Idem — mesmo endpoint, mesmo fluxo'),
            ('Dashboard', '/dashboard no Vercel — ao vivo', 'Idem — acesso via browser'),
        ],
        col_widths=[4 * cm, 6.5 * cm, 7 * cm],
        styles=styles
    ))
    story.append(Spacer(1, 0.4 * cm))

    # ── Seção 2: Arquitetura Atual ───────────────────────────────────────────
    story += section_header(2, 'Arquitetura Atual — MVP + Backend', styles)
    story.append(Paragraph(
        'O app Flutter opera em modo <b>offline-first</b>: toda bipagem e gravada imediatamente no '
        'SQLite local, garantindo que falhas de rede nunca interrompam o operador. Ao finalizar uma '
        'caixa, o SyncService envia um lote de coletas ao backend via POST /sync/batch. O FastAPI '
        'deployado no Vercel processa, valida barcodes contra a tabela pecas e persiste no Supabase.',
        styles['body']
    ))
    story.append(Spacer(1, 0.2 * cm))

    # Diagrama estado atual como tabela visual
    story.append(Paragraph('Fluxo de Componentes — Estado Atual', styles['subsection']))
    arch_atual = Table(
        [
            [
                Table([['Android + App'], ['Flutter · SQLite offline']],
                      colWidths=[4.5 * cm],
                      style=TableStyle([
                          ('BACKGROUND', (0, 0), (-1, -1), GREEN_BG),
                          ('ALIGN', (0, 0), (-1, -1), 'CENTER'),
                          ('FONTNAME', (0, 0), (0, 0), 'Arial-Bold'),
                          ('FONTNAME', (0, 1), (0, 1), 'Arial'),
                          ('FONTSIZE', (0, 0), (0, 0), 9),
                          ('FONTSIZE', (0, 1), (0, 1), 7.5),
                          ('TEXTCOLOR', (0, 0), (-1, -1), GREEN_TEXT),
                          ('TOPPADDING', (0, 0), (-1, -1), 6),
                          ('BOTTOMPADDING', (0, 0), (-1, -1), 6),
                          ('BOX', (0, 0), (-1, -1), 1, HexColor('#86efac')),
                          ('ROUNDEDCORNERS', [5]),
                      ])),
                Paragraph('  ->\nHTTPS\n/sync/batch', ParagraphStyle('arrow', fontName='Arial', fontSize=7.5,
                          textColor=GREEN_TEXT, alignment=TA_CENTER)),
                Table([['FastAPI · Vercel'], ['kyly-picking-backend']],
                      colWidths=[4.5 * cm],
                      style=TableStyle([
                          ('BACKGROUND', (0, 0), (-1, -1), BLUE_PROD),
                          ('ALIGN', (0, 0), (-1, -1), 'CENTER'),
                          ('FONTNAME', (0, 0), (0, 0), 'Arial-Bold'),
                          ('FONTNAME', (0, 1), (0, 1), 'Arial'),
                          ('FONTSIZE', (0, 0), (0, 0), 9),
                          ('FONTSIZE', (0, 1), (0, 1), 7.5),
                          ('TEXTCOLOR', (0, 0), (-1, -1), BLUE_TEXT),
                          ('TOPPADDING', (0, 0), (-1, -1), 6),
                          ('BOTTOMPADDING', (0, 0), (-1, -1), 6),
                          ('BOX', (0, 0), (-1, -1), 1, HexColor('#93c5fd')),
                          ('ROUNDEDCORNERS', [5]),
                      ])),
                Paragraph('  ->\nSQL\nqueries', ParagraphStyle('arrow2', fontName='Arial', fontSize=7.5,
                          textColor=KYLY_GRAY_T, alignment=TA_CENTER)),
                Table([['Supabase PostgreSQL'], ['sa-east-1 · Sao Paulo']],
                      colWidths=[4.5 * cm],
                      style=TableStyle([
                          ('BACKGROUND', (0, 0), (-1, -1), PURPLE_BG),
                          ('ALIGN', (0, 0), (-1, -1), 'CENTER'),
                          ('FONTNAME', (0, 0), (0, 0), 'Arial-Bold'),
                          ('FONTNAME', (0, 1), (0, 1), 'Arial'),
                          ('FONTSIZE', (0, 0), (0, 0), 9),
                          ('FONTSIZE', (0, 1), (0, 1), 7.5),
                          ('TEXTCOLOR', (0, 0), (-1, -1), HexColor('#6d28d9')),
                          ('TOPPADDING', (0, 0), (-1, -1), 6),
                          ('BOTTOMPADDING', (0, 0), (-1, -1), 6),
                          ('BOX', (0, 0), (-1, -1), 1, PURPLE_BD),
                          ('ROUNDEDCORNERS', [5]),
                      ])),
            ]
        ],
        colWidths=[4.5 * cm, 2.5 * cm, 4.5 * cm, 2.5 * cm, 4.5 * cm],
        style=TableStyle([
            ('VALIGN', (0, 0), (-1, -1), 'MIDDLE'),
            ('ALIGN', (0, 0), (-1, -1), 'CENTER'),
            ('TOPPADDING', (0, 0), (-1, -1), 8),
            ('BOTTOMPADDING', (0, 0), (-1, -1), 8),
        ])
    )
    story.append(arch_atual)
    story.append(Spacer(1, 0.3 * cm))
    story.append(highlight_box(
        'Sync real confirmado: POST /sync/batch testado ao vivo retornou '
        'coletas_processadas: 1, erros: [] para barcode 2000183-8532-4-0001. '
        'Dados persistidos no Supabase e visiveis no dashboard /dashboard em tempo real.',
        'SUCESSO', styles
    ))
    story.append(Spacer(1, 0.3 * cm))

    story.append(Paragraph('Componentes Ativos', styles['subsection']))
    story.append(kyly_table(
        [
            ['Componente', 'Tecnologia', 'Funcao', 'Status'],
            ('App Flutter', 'Flutter 3.x · Dart', 'Interface do operador — login, picking, divergencias, feedback visual e sonoro', 'Ativo'),
            ('SQLite Local', 'sqflite 2.x · schema v4', 'Fonte de verdade offline — 13 tabelas; coletas com flag sincronizado', 'Ativo'),
            ('SyncService', 'Dart · package:http', 'Enfileira pendentes e envia lote via POST /sync/batch ao finalizar caixa', 'Ativo'),
            ('Backend FastAPI', 'Python 3.12 · FastAPI', 'Processa sync, valida barcodes, atualiza status de caixas e serve dashboard', 'Ativo'),
            ('Supabase PostgreSQL', 'PostgreSQL 15 · Pooler', 'Banco centralizado na nuvem (sa-east-1) — schema identico ao SQLite', 'Ativo'),
            ('Dashboard ao Vivo', 'HTML + Chart.js', 'KPIs, timeline por hora, produtividade por operador, ultimas coletas', 'Ativo'),
            ('Leitura de Codigo', 'Camera / Teclado', 'Entrada manual ou camera (substitui scanner laser na producao)', 'MVP'),
        ],
        col_widths=[3 * cm, 3.5 * cm, 7.5 * cm, 2.5 * cm],
        styles=styles
    ))
    story.append(Spacer(1, 0.4 * cm))

    # ── Seção 3: Arquitetura de Produção ─────────────────────────────────────
    story += section_header(3, 'Producao — Hardware Datalogic no CD', styles)
    story.append(Paragraph(
        'A unica diferenca entre o estado atual (MVP + Backend) e a producao plena e o hardware do '
        'dispositivo. Os coletores Datalogic substituem os smartphones sem nenhuma alteracao no app '
        'ou no backend. Sao computadores moveis ruggedizados com scanner laser/imager integrado, '
        'projetados para operacoes de armazem como a da Kyly.',
        styles['body']
    ))
    story.append(Paragraph(
        'O app Flutter, o backend Vercel e o Supabase permanecem exatamente como estao — o Datalogic '
        'executa o mesmo APK Android e envia dados para o mesmo endpoint /sync/batch.',
        styles['body']
    ))
    story.append(Spacer(1, 0.2 * cm))

    # Diagrama Produção como tabela visual
    story.append(Paragraph('Fluxo de Componentes — Producao com Datalogic', styles['subsection']))
    arch_prod = Table(
        [
            [
                Table([['Datalogic Memor 11'], ['Android 10+ · Scanner laser']],
                      colWidths=[4.5 * cm],
                      style=TableStyle([
                          ('BACKGROUND', (0, 0), (-1, -1), GREEN_BG),
                          ('ALIGN', (0, 0), (-1, -1), 'CENTER'),
                          ('FONTNAME', (0, 0), (0, 0), 'Arial-Bold'),
                          ('FONTNAME', (0, 1), (0, 1), 'Arial'),
                          ('FONTSIZE', (0, 0), (0, 0), 9),
                          ('FONTSIZE', (0, 1), (0, 1), 7.5),
                          ('TEXTCOLOR', (0, 0), (-1, -1), GREEN_TEXT),
                          ('TOPPADDING', (0, 0), (-1, -1), 6),
                          ('BOTTOMPADDING', (0, 0), (-1, -1), 6),
                          ('BOX', (0, 0), (-1, -1), 1, HexColor('#86efac')),
                          ('ROUNDEDCORNERS', [5]),
                      ])),
                Paragraph('  ->\nWiFi CD', ParagraphStyle('arrow3', fontName='Arial', fontSize=8,
                          textColor=GREEN_TEXT, alignment=TA_CENTER)),
                Table([['FastAPI · Vercel'], ['mesmo backend']],
                      colWidths=[4.5 * cm],
                      style=TableStyle([
                          ('BACKGROUND', (0, 0), (-1, -1), BLUE_PROD),
                          ('ALIGN', (0, 0), (-1, -1), 'CENTER'),
                          ('FONTNAME', (0, 0), (0, 0), 'Arial-Bold'),
                          ('FONTNAME', (0, 1), (0, 1), 'Arial'),
                          ('FONTSIZE', (0, 0), (0, 0), 9),
                          ('FONTSIZE', (0, 1), (0, 1), 7.5),
                          ('TEXTCOLOR', (0, 0), (-1, -1), BLUE_TEXT),
                          ('TOPPADDING', (0, 0), (-1, -1), 6),
                          ('BOTTOMPADDING', (0, 0), (-1, -1), 6),
                          ('BOX', (0, 0), (-1, -1), 1, HexColor('#93c5fd')),
                          ('ROUNDEDCORNERS', [5]),
                      ])),
                Paragraph('  ->\nSQL', ParagraphStyle('arrow4', fontName='Arial', fontSize=8,
                          textColor=KYLY_GRAY_T, alignment=TA_CENTER)),
                Table([['Supabase PostgreSQL'], ['mesmo banco']],
                      colWidths=[4.5 * cm],
                      style=TableStyle([
                          ('BACKGROUND', (0, 0), (-1, -1), PURPLE_BG),
                          ('ALIGN', (0, 0), (-1, -1), 'CENTER'),
                          ('FONTNAME', (0, 0), (0, 0), 'Arial-Bold'),
                          ('FONTNAME', (0, 1), (0, 1), 'Arial'),
                          ('FONTSIZE', (0, 0), (0, 0), 9),
                          ('FONTSIZE', (0, 1), (0, 1), 7.5),
                          ('TEXTCOLOR', (0, 0), (-1, -1), HexColor('#6d28d9')),
                          ('TOPPADDING', (0, 0), (-1, -1), 6),
                          ('BOTTOMPADDING', (0, 0), (-1, -1), 6),
                          ('BOX', (0, 0), (-1, -1), 1, PURPLE_BD),
                          ('ROUNDEDCORNERS', [5]),
                      ])),
            ]
        ],
        colWidths=[4.5 * cm, 2.5 * cm, 4.5 * cm, 2.5 * cm, 4.5 * cm],
        style=TableStyle([
            ('VALIGN', (0, 0), (-1, -1), 'MIDDLE'),
            ('ALIGN', (0, 0), (-1, -1), 'CENTER'),
            ('TOPPADDING', (0, 0), (-1, -1), 8),
            ('BOTTOMPADDING', (0, 0), (-1, -1), 8),
        ])
    )
    story.append(arch_prod)
    story.append(Spacer(1, 0.2 * cm))
    story.append(highlight_box(
        'Offline-first preservado na producao: mesmo com backend real, o SQLite local continua '
        'funcionando como cache. Se o WiFi do CD cair durante um turno, o operador continua bipando '
        'normalmente — os dados sao sincronizados automaticamente quando a conexao volta.',
        'SUCESSO', styles
    ))
    story.append(Spacer(1, 0.4 * cm))

    # ── Seção 4: Dispositivos Datalogic ─────────────────────────────────────
    story += section_header(4, 'Dispositivos Datalogic', styles)
    story.append(Paragraph(
        'A Datalogic e fabricante de coletores de dados industriais amplamente utilizados em centros '
        'de distribuicao de vestuario e e-commerce. Os modelos recomendados para o perfil da Kyly sao '
        'da linha Memor (compacta, para picking em corredor) e Skorpio (pistola ergonomica, para '
        'volumes maiores de bipagens por hora).',
        styles['body']
    ))
    story.append(Spacer(1, 0.2 * cm))

    story.append(Paragraph('Especificacoes Tecnicas', styles['subsection']))
    story.append(kyly_table(
        [
            ['Especificacao', 'Valor', 'Relevancia para o Picking'],
            ('Sistema Operacional', 'Android 10+', 'Suporta APKs Flutter sem adaptacao adicional'),
            ('Scanner integrado', 'Laser / Imager 2D', 'Le Code 128, QR Code, DataMatrix ate 6 m de distancia'),
            ('Conectividade', 'WiFi 802.11 a/b/g/n/ac dual-band', 'Roaming continuo entre APs no corredor do CD'),
            ('Bateria', '3.600 a 7.000 mAh', 'Duracao de turno completo (8 h) com uso intensivo'),
            ('Certificacao', 'IP54 / MIL-STD-810G', 'Resistente a poeira, umidade e quedas de 1,2 m'),
            ('Distribuicao APK', 'MDM / ADB frota', 'Via SOTI MobiControl, VMware Workspace ONE ou ADB'),
        ],
        col_widths=[4 * cm, 5 * cm, 8.5 * cm],
        styles=styles
    ))
    story.append(Spacer(1, 0.3 * cm))

    story.append(Paragraph('Modelos Recomendados', styles['subsection']))
    story.append(kyly_table(
        [
            ['Modelo', 'Fator de Forma', 'Recomendado para', 'Obs.'],
            ('Memor 11', 'Smartphone industrial', 'Picking em corredor (perfil atual da Kyly)', 'Mais leve; display 5"'),
            ('Memor 20', 'Touchscreen grande', 'Supervisores / conferencia com multiplos itens', 'Display 5,5"; maior visibilidade'),
            ('Skorpio X5', 'Pistola ergonomica', 'Picking de alto volume (muitas bipagens/hora)', 'Gatilho de scanner; menos fadiga de pulso'),
        ],
        col_widths=[3 * cm, 4 * cm, 6.5 * cm, 4 * cm],
        styles=styles
    ))
    story.append(Spacer(1, 0.2 * cm))
    story.append(highlight_box(
        'Integracao zero-code com o app: os coletores Datalogic emitem leituras do scanner como '
        'eventos de teclado Android (KeyEvent). O ScanField do app captura via TextField + onSubmitted, '
        'tornando a troca de camera para scanner laser plug-and-play — nenhuma linha de codigo muda.',
        'DICA', styles
    ))
    story.append(Spacer(1, 0.4 * cm))

    # ── Seção 5: Endpoints FastAPI ───────────────────────────────────────────
    story += section_header(5, 'Backend FastAPI — Endpoints Implementados', styles)
    story.append(Paragraph(
        'Backend em producao em kyly-picking-backend.vercel.app com FastAPI + SQLAlchemy conectado '
        'ao Supabase PostgreSQL. Migrations aplicadas e banco populado com dados de demonstracao '
        '(seed_demo.py + seed_pecas.py). Endpoints marcados como ATIVO ja estao deployados.',
        styles['body']
    ))
    story.append(Spacer(1, 0.2 * cm))
    story.append(kyly_table(
        [
            ['Metodo', 'Endpoint', 'Status', 'Funcao'],
            ('POST', '/sync/batch', 'ATIVO', 'Sync em lote — valida barcodes contra tabela pecas, atualiza status da caixa'),
            ('GET',  '/dashboard', 'ATIVO', 'Painel HTML ao vivo com KPIs, timeline, produtividade e ultimas coletas'),
            ('GET',  '/dashboard/resumo', 'ATIVO', 'KPIs do dia — pecas, bipes, taxa de acerto, caixas, divergencias, operadores'),
            ('GET',  '/dashboard/timeline', 'ATIVO', 'Coletas por hora (validas e erros) para o grafico de linha'),
            ('GET',  '/dashboard/produtividade', 'ATIVO', 'Pecas por operador no dia — para o grafico de barras'),
            ('GET',  '/dashboard/divergencias', 'ATIVO', 'Divergencias por motivo — para o grafico donut'),
            ('GET',  '/dashboard/ultimas-coletas', 'ATIVO', 'Ultimas 14 bipagens com hora, operador, codigo e resultado'),
            ('POST', '/auth/supervisor', 'ATIVO', 'Autentica supervisor pelo codigo do cracha'),
            ('POST', '/auth/operador', 'ATIVO', 'Autentica operador e cria sessao de trabalho'),
            ('GET',  '/caixas/{papeleta}', 'PROD', 'Retorna caixa com itens, qtds planejadas e enderecos'),
            ('GET',  '/estoque/{id}/enderecos', 'PROD', 'Enderecos alternativos de estoque — bottom sheet de desvio'),
        ],
        col_widths=[2 * cm, 4.8 * cm, 1.8 * cm, 9 * cm],
        styles=styles
    ))
    story.append(Spacer(1, 0.2 * cm))
    story.append(highlight_box(
        'Autenticacao: o login do operador ocorre contra o SQLite local (offline-first). '
        'Os endpoints /auth/* existem no backend para futura integracao online-first na producao. '
        'Na producao plena as chamadas seriam autenticadas com token Authorization: Bearer.',
        'DICA', styles
    ))
    story.append(Spacer(1, 0.4 * cm))

    # ── Seção 6: Fluxo de Dados ──────────────────────────────────────────────
    story += section_header(6, 'Fluxo de Dados — Ciclo de Vida de uma Bipagem', styles)
    story.append(Paragraph(
        'A tabela abaixo descreve o comportamento atual do sistema (offline-first com sync em lote) '
        'e como o mesmo fluxo funciona no hardware Datalogic sem nenhuma mudanca de codigo.',
        styles['body']
    ))
    story.append(Spacer(1, 0.2 * cm))
    story.append(kyly_table(
        [
            ['Evento', 'Atual (Android + Backend)', 'Com Datalogic (Producao)'],
            ('Login do operador',
             'Consulta operadores e sessoes no SQLite; cria sessao offline',
             'Identico — SQLite local no Datalogic; sem chamada de rede no login'),
            ('Abertura de caixa',
             'Consulta caixas + itens_caixa no SQLite local pre-populado',
             'Identico — eventual sincronismo com GET /caixas/{papeleta}'),
            ('Bipagem de peca',
             'INSERT em coletas com sincronizado = 0 no SQLite',
             'Identico — scanner laser emite KeyEvent; app processa igual a camera'),
            ('Divergencia (defeito)',
             'INSERT em divergencias com sincronizado = 0',
             'Identico — registrado local, enviado no proximo batch'),
            ('Finalizar caixa',
             'SyncService envia POST /sync/batch -> Vercel -> Supabase; sincronizado = 1',
             'Identico — mesmo endpoint, resultado visivel no dashboard em segundos'),
            ('WiFi ausente',
             'Operacao continua no SQLite; SyncService retorna erro, tenta novamente',
             'Identico — offline-first garante que a operacao nao para'),
            ('Dashboard supervisor',
             'Acessa /dashboard no Vercel — dados atualizados a cada sync do app',
             'Identico — dashboard funciona em qualquer browser com acesso ao Vercel'),
        ],
        col_widths=[3.5 * cm, 6.5 * cm, 7.5 * cm],
        styles=styles
    ))
    story.append(Spacer(1, 0.4 * cm))

    # ── Seção 7: Rede e Conectividade ────────────────────────────────────────
    story += section_header(7, 'Rede e Conectividade no CD', styles)
    story.append(Paragraph(
        'A operacao de picking percorre longas distancias no corredor. A cobertura WiFi precisa ser '
        'continua e sem zonas mortas para que o sync ocorra em tempo real. Abaixo estao os requisitos '
        'minimos para suportar a frota de coletores Datalogic.',
        styles['body']
    ))
    story.append(Spacer(1, 0.2 * cm))
    story.append(kyly_table(
        [
            ['Parametro', 'Minimo Recomendado', 'Justificativa'],
            ('Cobertura', '100% dos corredores e plataformas', 'Qualquer zona morta causa perda de sync e possivel inconsistencia de dados'),
            ('Banda por dispositivo', '~50 Kbps por coletor ativo', 'Cada bipagem envia payload JSON ~500 bytes; latencia importa mais que throughput'),
            ('Latencia', '< 200 ms para o backend', 'Operador nao deve perceber delay entre bipar e ver o feedback na tela'),
            ('Roaming entre APs', 'IEEE 802.11r (Fast BSS Transition)', 'Evita interrupcao do TCP ao mudar de AP entre corredores'),
            ('Separacao de rede', 'VLAN dedicada para coletores', 'Isola trafego de picking do WiFi administrativo e de visitantes'),
            ('Redundancia', 'Link de internet redundante (failover)', 'Garante acesso ao Vercel/Supabase mesmo com falha do ISP primario'),
        ],
        col_widths=[4 * cm, 5 * cm, 8.5 * cm],
        styles=styles
    ))
    story.append(Spacer(1, 0.2 * cm))
    story.append(highlight_box(
        'Tolerancia a falhas garantida pelo design: quedas de rede nunca interrompem a operacao. '
        'O SyncService exibe o banner de "registros pendentes" e sincroniza automaticamente quando '
        'o WiFi volta — sem intervencao manual do operador necessaria.',
        'SUCESSO', styles
    ))
    story.append(Spacer(1, 0.4 * cm))

    # ── Seção 8: Roteiro de Implantação ──────────────────────────────────────
    story += section_header(8, 'Roteiro de Implantacao — Da Prova de Conceito a Producao', styles)
    story.append(Paragraph(
        'As etapas 1 a 4 foram concluidas durante o desenvolvimento do projeto. O que resta para '
        'a producao plena e o provisionamento do hardware industrial e a infraestrutura de rede no CD.',
        styles['body']
    ))
    story.append(Spacer(1, 0.2 * cm))
    story.append(kyly_table(
        [
            ['Passo', 'Entregavel', 'Status', 'Esforco'],
            ('1. App Flutter',
             'Logica de negocio completa — picking, divergencias, coleta parcial, enderecos, '
             'feedback sonoro e SyncService com logica offline',
             'Concluido', '—'),
            ('2. Schema e banco',
             'Migrations aplicadas no Supabase (qperggreukqzjeykompv · sa-east-1); '
             'schema identico ao SQLite; 150 pecas fisicas populadas via seed_pecas.py',
             'Concluido', '—'),
            ('3. Backend FastAPI no Vercel',
             'Routers implementados: sync, auth, dashboard (6 endpoints + HTML), caixas, estoque. '
             'DATABASE_URL configurada como env var apontando para Transaction Pooler Supabase',
             'Concluido', '—'),
            ('4. SyncService conectado',
             'kApiBaseUrl atualizado para kyly-picking-backend.vercel.app. '
             'Testado ao vivo: coletas_processadas: 1, erros: [] para barcode real do app',
             'Concluido', '—'),
            ('5. Provisionar coletores',
             'Instalar APK nos Datalogic via MDM ou ADB; configurar WiFi corporativo; '
             'validar captura do scanner com ScanField (plug-and-play)',
             'Pendente', '1 dia'),
            ('6. Infraestrutura de rede',
             'Cobertura WiFi 100%, VLAN dedicada, 802.11r, link redundante e '
             'liberacao HTTPS para Vercel no firewall do CD',
             'Pendente', 'TI / Infra'),
            ('7. Piloto e go-live',
             'Piloto com 2-3 operadores reais por 1 semana; validar latencia e qualidade de '
             'leitura; monitorar dashboard; expandir para toda a frota apos aprovacao',
             'Pendente', '1-2 semanas'),
        ],
        col_widths=[3 * cm, 8.5 * cm, 2.5 * cm, 2.5 * cm],
        styles=styles
    ))
    story.append(Spacer(1, 0.4 * cm))

    _build_with_cover(out_path, story,
                      'Documentacao de Infraestrutura',
                      'Kyly Picking App · MVP + Backend + Datalogic · v2.0 · 2026',
                      doc_name)
    print(f'  OK: {out_path}')


# ─────────────────────────────────────────────────────────────────────────────
# Utilitários de build
# ─────────────────────────────────────────────────────────────────────────────
def _merge_pdfs(cover_buf, body_buf, out_path):
    """Merge cover (BytesIO) + body (BytesIO) into out_path using pypdf."""
    try:
        from pypdf import PdfWriter, PdfReader
    except ImportError:
        from PyPDF2 import PdfWriter, PdfReader

    writer = PdfWriter()
    cover_buf.seek(0)
    body_buf.seek(0)
    for reader in [PdfReader(cover_buf), PdfReader(body_buf)]:
        for page in reader.pages:
            writer.add_page(page)
    with open(out_path, 'wb') as f:
        writer.write(f)


def _build_with_cover(out_path, story, title, subtitle, doc_name):
    import io
    from reportlab.pdfgen import canvas as _cv

    # Cover
    cover_buf = io.BytesIO()
    c = _cv.Canvas(cover_buf, pagesize=A4)
    draw_cover(c, title, subtitle)
    c.save()

    # Body
    body_buf = io.BytesIO()
    on_page = make_page_callback(doc_name)
    doc = BaseDocTemplate(
        body_buf, pagesize=A4,
        leftMargin=1.5 * cm, rightMargin=1.5 * cm,
        topMargin=2 * cm, bottomMargin=2 * cm
    )
    frame = Frame(1.5 * cm, 2 * cm, PAGE_W - 3 * cm, PAGE_H - 3.8 * cm, id='normal')
    tmpl = PageTemplate(id='main', frames=[frame], onPage=on_page)
    doc.addPageTemplates([tmpl])
    doc.build(story)

    _merge_pdfs(cover_buf, body_buf, out_path)


# ─────────────────────────────────────────────────────────────────────────────
# MAIN
# ─────────────────────────────────────────────────────────────────────────────
if __name__ == '__main__':
    styles = make_styles()

    print('Gerando PDFs...')

    gerar_uml(
        os.path.join(DOCS_DIR, 'uml', 'uml-diagramas.pdf'),
        styles
    )
    gerar_mer(
        os.path.join(DOCS_DIR, 'mer', 'mer.pdf'),
        styles
    )
    gerar_dicionario(
        os.path.join(DOCS_DIR, 'dicionario de dados', 'dicionario-dados.pdf'),
        styles
    )
    gerar_manual(
        os.path.join(DOCS_DIR, 'manual', 'manual-usuario.pdf'),
        styles
    )
    gerar_infraestrutura(
        os.path.join(DOCS_DIR, 'infraestrutura', 'infraestrutura.pdf'),
        styles
    )

    print('\nTodos os PDFs gerados com sucesso!')
