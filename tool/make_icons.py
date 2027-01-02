"""Writes the round SVG icon set to assets/icons. Run: python3 tool/make_icons.py

Every icon is a navy glyph; the app draws the circle in the page's own colour. Only the small accent tells
the category: orange for Daily Life, blue for Money, green for Health, violet for
Calculators. {m} is the glyph colour and {a} the accent."""
import pathlib

OUT = pathlib.Path(__file__).parent.parent / 'assets' / 'icons'
S = 'fill="none" stroke-linecap="round" stroke-linejoin="round" stroke-width'

DAILY = {
    'notes': ('#FFC15E', '#E58A1F', '<path d="M24 17h12l8 8v18a4 4 0 0 1-4 4H24a4 4 0 0 1-4-4V21a4 4 0 0 1 4-4z" fill="{m}"/><path d="M36 17l8 8h-6a2 2 0 0 1-2-2z" fill="{a}"/><path d="M26 31h12M26 37h12M26 25h5" stroke="{a}" ' + S + '="2.4"/>'),
    'shopping': ('#8CC56A', '#4C8F3C', '<path d="M24.5 28l5-10M39.5 28l-5-10" stroke="{a}" ' + S + '="3.2"/><path d="M17.5 27h29a1.6 1.6 0 0 1 1.6 2l-3.300 14.500a4 4 0 0 1-3.900 3.100H23.100a4 4 0 0 1-3.900-3.100L15.900 29a1.600 1.600 0 0 1 1.600-2z" fill="{m}"/><path d="M26 33v7M32 33v7M38 33v7" stroke="{a}" ' + S + '="2.6"/>'),
    'todo': ('#FF9A6B', '#D9552B', '<rect x="19" y="19" width="26" height="28" rx="6" fill="{m}"/><rect x="26" y="15.500" width="12" height="7" rx="3.500" fill="{a}"/><path d="M25.500 34l4.700 4.700 8.800-9.400" stroke="{a}" ' + S + '="3.600"/>'),
    'birthdays': ('#FF8FA8', '#D2466C', '<rect x="17.500" y="34" width="29" height="13" rx="3.500" fill="{m}"/><path d="M22 27h20a3 3 0 0 1 3 3v4H19v-4a3 3 0 0 1 3-3z" fill="{a}"/><path d="M19 37.500c3.200 3.200 5.400 3.200 8.700 0 3.200 3.200 5.400 3.200 8.600 0 3.200 3.200 5.500 3.200 8.700 0" stroke="{a}" ' + S + '="2.400"/><path d="M32 26v-4.500" stroke="{m}" ' + S + '="3"/><path d="M32 13.500c2 2.300 2.600 3.200 2.600 4.300a2.600 2.600 0 0 1-5.200 0c0-1.100.600-2 2.600-4.300z" fill="{m}"/>'),
    'medicine': ('#C79BF0', '#8250BE', '<g transform="rotate(-45 32 32)"><rect x="15.500" y="24" width="33" height="16" rx="8" fill="{m}"/><path d="M32 24h8.500a8 8 0 0 1 0 16H32z" fill="{a}"/><path d="M22 28.500h5" stroke="{a}" ' + S + '="2.200"/></g>'),
}
MONEY = {
    'expenses': '<path d="M20.500 23.500L38 17a2.600 2.600 0 0 1 3.500 2.400v4.100z" fill="{a}"/><rect x="16.500" y="22" width="31" height="24" rx="5" fill="{m}"/><path d="M47.500 30.500H39a4 4 0 0 0 0 8h8.500z" fill="{a}"/><circle cx="39.800" cy="34.500" r="1.700" fill="{m}"/>',
    'accounts': '<rect x="15.500" y="20" width="33" height="24" rx="5" fill="{m}"/><path d="M15.500 26h33v5h-33z" fill="{a}"/><path d="M21 38h8M40 38h3" stroke="{a}" ' + S + '="2.800"/>',
    'messages': '<path d="M20.500 17.500h23a5 5 0 0 1 5 5v14a5 5 0 0 1-5 5H32l-8 7v-7h-3.500a5 5 0 0 1-5-5v-14a5 5 0 0 1 5-5z" fill="{m}"/><path d="M26.500 23.500h11M26.500 28h11M27.500 23.500c6.500 0 6.500 7.500 0 7.500l6 6" stroke="{a}" ' + S + '="2.600"/>',
    'tracker': '<rect x="20" y="15.500" width="24" height="33" rx="5" fill="{m}"/><path d="M27 25h10M27 29.500h10M28 25c6 0 6 7 0 7l6 6.500" stroke="{a}" ' + S + '="2.600"/><path d="M29.500 44h5" stroke="{a}" ' + S + '="2.200"/>',
    'payments': '<rect x="17.500" y="20" width="29" height="26.500" rx="5" fill="{m}"/><path d="M22.500 20h19a5 5 0 0 1 5 5v3.500h-29V25a5 5 0 0 1 5-5z" fill="{a}"/><path d="M25 16.500v6M39 16.500v6" stroke="{m}" ' + S + '="3"/><path d="M32 33v5l3.400 2.200" stroke="{a}" ' + S + '="2.800"/>',
    'budgets': '<path d="M29.500 19.500v15h15a15 15 0 1 1-15-15z" fill="{m}"/><path d="M34 15.500a14.500 14.500 0 0 1 14.500 14.500H34z" fill="{a}"/>',
    'savings': '<rect x="17" y="41" width="21" height="6" rx="3" fill="{m}"/><rect x="19" y="33.500" width="21" height="6" rx="3" fill="{m}"/><rect x="17" y="26" width="21" height="6" rx="3" fill="{m}"/><circle cx="41" cy="21" r="7" fill="{a}"/><path d="M41 18v6M38 21h6" stroke="{m}" ' + S + '="2"/>',
    'loans': '<path d="M32 15.500l15.500 8.200v3.300h-31v-3.300z" fill="{m}"/><path d="M22 30.500v8.500M32 30.500v8.500M42 30.500v8.500" stroke="{a}" ' + S + '="4"/><rect x="16.500" y="42" width="31" height="4.600" rx="2" fill="{m}"/>',
    'reports': '<rect x="18" y="33" width="7" height="13.500" rx="2" fill="{m}"/><rect x="28.500" y="26" width="7" height="20.500" rx="2" fill="{a}"/><rect x="39" y="19" width="7" height="27.500" rx="2" fill="{m}"/><path d="M19 25l8.500-7" stroke="{a}" ' + S + '="2.600"/>',
    'add_expense': '<path d="M23.500 40.500l17-17M27 23.500h13.500V37" stroke="{m}" ' + S + '="4.600"/>',
    'add_income': '<path d="M40.500 23.500l-17 17M37 40.500H23.500V27" stroke="{m}" ' + S + '="4.600"/>',
}
HEALTH = {
    'hospitals': '<path d="M32 14.500a14.500 14.500 0 0 1 14.500 14.500c0 9.600-9.700 16.800-14.500 20.500-4.800-3.700-14.500-10.900-14.500-20.500A14.500 14.500 0 0 1 32 14.500z" fill="{m}"/><path d="M32 22.500v13M25.500 29h13" stroke="{a}" ' + S + '="4.600"/>',
    'weather': '<circle cx="25" cy="25" r="7.500" fill="{a}"/><path d="M25 12.500v2.500M12.500 25H15M16.200 16.200l1.800 1.800M33.800 16.200L32 18" stroke="{a}" ' + S + '="2.800"/><path d="M24 46.500a7.500 7.500 0 0 1-.600-15 10.500 10.500 0 0 1 20-1.600A8.400 8.400 0 0 1 42.500 46.500z" fill="{m}"/>',
    'bmi': '<circle cx="32" cy="19.500" r="4.600" fill="{a}"/><path d="M21.500 28.500c7 2 14 2 21 0M32 30v8M27 47l5-9.500 5 9.500" stroke="{m}" ' + S + '="4.200"/>',
    'water': '<path d="M32 14.500c6.200 7.900 11.500 13.600 11.500 20.500a11.500 11.500 0 0 1-23 0c0-6.900 5.300-12.600 11.500-20.500z" fill="{m}"/><path d="M26 36a6 6 0 0 0 5.500 5.500" stroke="{a}" ' + S + '="2.800"/>',
    'walking': '<g fill="{m}"><ellipse cx="25.500" cy="24.500" rx="5" ry="7.500" transform="rotate(-8 25.500 24.500)"/><ellipse cx="27" cy="37.500" rx="3.600" ry="3.800"/></g><g fill="{a}"><ellipse cx="39" cy="30.500" rx="5" ry="7.500" transform="rotate(8 39 30.500)"/><ellipse cx="37.500" cy="43.500" rx="3.600" ry="3.800"/></g>',
    'weight': '<rect x="17.500" y="18" width="29" height="29" rx="8" fill="{m}"/><path d="M24 31a8 8 0 0 1 16 0z" fill="{a}"/><path d="M32 30.500l3-4" stroke="{m}" ' + S + '="2.200"/><path d="M27 40h10" stroke="{a}" ' + S + '="2.600"/>',
    'health_notes': '<path d="M32 47S16.500 38.500 16.500 27.800A8 8 0 0 1 32 24.500a8 8 0 0 1 15.500 3.300C47.500 38.500 32 47 32 47z" fill="{m}"/><path d="M20.500 32.500h5.500l3-5 4.500 9 2.800-4H43" stroke="{a}" ' + S + '="2.600"/>',
}
CALC = {
    'emi': '<path d="M30.700 16.500a2 2 0 0 1 2.600 0l14 11.800c1.200 1 .5 2.700-1 2.700H44v13a2.500 2.500 0 0 1-2.500 2.500h-19A2.500 2.500 0 0 1 20 44V31h-2.300c-1.500 0-2.200-1.700-1-2.700z" fill="{m}"/><path d="M36.500 31.500l-9 9.500" stroke="{a}" ' + S + '="2.800"/><circle cx="28" cy="32" r="2.300" fill="{a}"/><circle cx="36" cy="40.500" r="2.300" fill="{a}"/>',
    'gst': '<path d="M20 19a2.500 2.500 0 0 1 2.500-2.500h19A2.500 2.500 0 0 1 44 19v28.500l-4-3-4 3-4-3-4 3-4-3-4 3z" fill="{m}"/><path d="M26 24h12M26 30.500h12M26 37h6" stroke="{a}" ' + S + '="2.800"/>',
    'age': '<path d="M23 17h18v3.500C41 26 35 28 35 32s6 6 6 11.500V47H23v-3.500C23 38 29 36 29 32s-6-6-6-11.500z" fill="{m}"/><path d="M27 44.500c.3-3 5-5 5-5s4.700 2 5 5z" fill="{a}"/><path d="M21 17h22M21 47h22" stroke="{a}" ' + S + '="3"/>',
    'percentage': '<path d="M42 20.500l-20 23" stroke="{a}" ' + S + '="4.200"/><circle cx="24" cy="24" r="5" stroke="{m}" fill="none" stroke-width="4"/><circle cx="40" cy="40" r="5" stroke="{m}" fill="none" stroke-width="4"/>',
    'discount': '<path d="M17.500 20.500a3 3 0 0 1 3-3h11.300a3 3 0 0 1 2.100.900l12.700 12.700a3 3 0 0 1 0 4.200L35.300 46.600a3 3 0 0 1-4.200 0L18.400 33.900a3 3 0 0 1-.900-2.100z" fill="{m}"/><circle cx="25" cy="25" r="2.800" fill="{a}"/><path d="M30.500 37l6.500-6.500" stroke="{a}" ' + S + '="2.800"/>',
    'interest': '<path d="M18 38l9-9 6.500 5.500L45 21.500" stroke="{m}" ' + S + '="4.200"/><path d="M37 20.500h9v9" stroke="{m}" ' + S + '="4.200"/><path d="M18 46h28" stroke="{a}" ' + S + '="3"/>',
    'date_difference': '<rect x="15" y="21" width="14" height="22" rx="4" fill="{m}"/><rect x="35" y="21" width="14" height="22" rx="4" fill="{m}"/><path d="M15 27h14M35 27h14" stroke="{a}" stroke-width="2.200"/><path d="M24 35h16M36.500 31.500L40 35l-3.500 3.500" stroke="{a}" ' + S + '="2.800"/>',
}
# Tinted by the app; the faint parts give a two-tone look.
NAV = {
    'home': '<path d="M11 3.300a1.600 1.600 0 0 1 2 0l7.400 6a1.600 1.600 0 0 1 .600 1.300V19a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-8.400a1.600 1.600 0 0 1 .600-1.300z" fill-opacity=".3"/><path d="M9 21v-5a3 3 0 0 1 6 0v5zM11 3.300a1.600 1.600 0 0 1 2 0l7.800 6.300-1.300 1.600L12 5.100l-7.500 6.100-1.300-1.600z"/>',
    'daily': '<circle cx="12" cy="12" r="4.600"/><path d="M12 2v2.500M12 19.500V22M2 12h2.500M19.500 12H22M4.900 4.900l1.800 1.800M17.300 17.300l1.800 1.800M19.100 4.900l-1.800 1.800M6.700 17.300l-1.800 1.800" stroke="#000" stroke-opacity=".55" ' + S + '="2.200"/>',
    'money': '<path d="M5 6l11-3.300a1.500 1.500 0 0 1 2 1.400V6z" fill-opacity=".45"/><path d="M5 6h14a2.500 2.500 0 0 1 2.500 2.500V10H16a3.500 3.500 0 0 0 0 7h5.500v1.500A2.500 2.500 0 0 1 19 21H5a2.500 2.500 0 0 1-2.500-2.500v-10A2.500 2.500 0 0 1 5 6z"/><rect x="14.500" y="11.700" width="7.500" height="3.600" rx="1.800" fill-opacity=".45"/>',
    'health': '<path d="M12 21S2.500 15.600 2.500 8.900A5 5 0 0 1 12 6.500a5 5 0 0 1 9.500 2.400C21.500 15.600 12 21 12 21z" fill-opacity=".3"/><path d="M3 12.500h4.500l1.800-3.500 3.200 6.500 2-3H21" stroke="#000" ' + S + '="2.200"/>',
    'settings': '<path d="M4 7h16M4 17h16" stroke="#000" stroke-opacity=".4" ' + S + '="2.600"/><circle cx="15.500" cy="7" r="3.400"/><circle cx="8.500" cy="17" r="3.400"/>',
    'calc': '<rect x="3.500" y="2.500" width="17" height="19" rx="4" fill-opacity=".3"/><rect x="6.500" y="5.500" width="11" height="4.200" rx="1.400"/><circle cx="8" cy="13.500" r="1.500"/><circle cx="12" cy="13.500" r="1.500"/><circle cx="16" cy="13.500" r="1.500"/><circle cx="8" cy="17.800" r="1.500"/><circle cx="12" cy="17.800" r="1.500"/><circle cx="16" cy="17.800" r="1.500"/>',
}


NAVY = '#12306B'
ACCENT = {'daily': '#F5822A', 'money': '#1C7BE0', 'health': '#17A86B', 'calc': '#7A63F1'}


def badge(name, circle, main, accent, glyph):
    (OUT / f'{name}.svg').write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">'
        + (f'<circle cx="32" cy="32" r="32" fill="{circle}"/>' if circle else '')
        + glyph.replace('{m}', main).replace('{a}', accent) + '</svg>\n')


OUT.mkdir(parents=True, exist_ok=True)
for old in OUT.glob('*.svg'):
    old.unlink()
for world, icons in [('daily', {n: g for n, (_, _, g) in DAILY.items()}), ('money', MONEY), ('health', HEALTH), ('calc', CALC)]:
    accent = ACCENT[world]
    for n, g in icons.items():
        badge(n, None, NAVY, accent, g)
# Solid versions for the quick actions.
for n, g in [('expense', MONEY['add_expense']), ('income', MONEY['add_income']), ('due', MONEY['payments']), ('note', DAILY['notes'][2])]:
    badge(f'quick_{n}', NAVY, '#FFFFFF', '#19B5F1', g)
# The search on Home.
badge('search', None, NAVY, '#1C7BE0', '<path d="M41.500 41.500L53 53" stroke="{a}" ' + S + '="8"/><circle cx="27.500" cy="27.500" r="17" fill="#D6EAFD" stroke="{m}" stroke-width="5.500"/><path d="M18.500 27.500a9 9 0 0 1 9-9" stroke="#FFFFFF" ' + S + '="4"/><path d="M51 6c1 5 3 7 8 8-5 1-7 3-8 8-1-5-3-7-8-8 5-1 7-3 8-8z" fill="#F9B52B"/>')
for n, g in NAV.items():
    (OUT / f'nav_{n}.svg').write_text(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">{g}</svg>\n')
