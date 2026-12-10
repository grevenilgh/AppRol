import sys, pypdf
r = pypdf.PdfReader(sys.argv[1])
with open(sys.argv[2], 'w', encoding='utf-8') as f:
    for i, p in enumerate(r.pages):
        f.write(f'\n=====PAGINA {i+1}=====\n')
        f.write(p.extract_text() or '')
