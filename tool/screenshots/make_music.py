# Erfundene Beispielstücke für die Bildschirmfotos (Zufallsmelodien, fester Startwert).
# Braucht LilyPond. Aufruf: python3 make_music.py <ausgabeordner>
import random, subprocess, sys, os
out = sys.argv[1]
NOTES = ['c','d','e','f','g','a','b']
# Tonart -> (lilypond key, Tonleiterstufen als (Name, Oktavlage))
KEYS = {
 'G': ('g \\major', ['g','a','b','c','d','e','fis'], ['G','C','D','Em','Am','D7']),
 'A': ('a \\major', ['a','b','cis','d','e','fis','gis'], ['A','D','E','F#m','Bm','E7']),
 'D': ('d \\major', ['d','e','fis','g','a','b','cis'], ['D','G','A','Bm','Em','A7']),
 'F': ('f \\major', ['f','g','a','bes','c','d','e'], ['F','Bb','C','Dm','Gm','C7']),
 'C': ('c \\major', ['c','d','e','f','g','a','b'], ['C','F','G','Am','Dm','G7']),
 'Em': ('e \\minor', ['e','fis','g','a','b','c','dis'], ['Em','Am','B7','C','G','D']),
 'Am': ('a \\minor', ['a','b','c','d','e','f','gis'], ['Am','Dm','E7','F','C','G']),
}
LILY_CH = {'#':'is','b':'es'}
def chord(c):
    root = c[0].lower(); rest = c[1:]
    if rest.startswith('#'): root += 'is'; rest = rest[1:]
    elif rest.startswith('b'): root += 'es'; rest = rest[1:]
    q = ''
    if rest == 'm': q = ':m'
    elif rest == '7': q = ':7'
    return root + '1' + q

def melody(rng, scale, bars, meter):
    # Stufen 0..13 (zwei Oktaven ab Grundton der unteren Oktave), Start in der Mitte
    pos = 7; out = []
    beats = 4 if meter == '4/4' else 3
    patterns4 = [[4,4,4,4],[2,4,4],[4,8,8,4,4],[8,8,8,8,4,4],[4.5,8,4,4],[2,2],[4,4,2],[8,8,4,2]]
    patterns3 = [[4,4,4],[2,4],[4.5,8,4],[8,8,4,4],[2.5]]
    for b in range(bars):
        pat = rng.choice(patterns4 if beats == 4 else patterns3)
        if b % 8 == 7: pat = [1] if beats == 4 else [2.5]
        for d in pat:
            pos += rng.choice([-2,-1,-1,0,1,1,2,3,-3])
            pos = max(2, min(12, pos))
            if b % 8 == 7: pos = 7
            name = scale[pos % 7]
            base = NOTES.index(scale[0][0])
            octv = (base + pos) // 7
            mark = "'" * (1 + octv) if base < 4 else "'" * octv
            dur = {4.5:'4.',2.5:'2.'}.get(d, str(int(d)))
            out.append(name + mark + dur)
        out.append('|')
        if b % 8 == 7 and b < bars - 1: out.append('\\mark \\default')
    return ' '.join(out)

def piece(fname, title, composer, key, meter, bars, seed, tempo, sub=None):
    rng = random.Random(seed)
    lykey, scale, chords = KEYS[key]
    mel = melody(rng, scale, bars, meter)
    prog = []
    for b in range(bars):
        c = chords[0] if b % 8 in (0,7) else rng.choice(chords)
        prog.append(chord(c) if meter == '4/4' else chord(c).replace('1','2.',1))
    marks = ''
    src = f'''\\version "2.24.0"
\\header {{ title = "{title}" composer = "{composer}" {('subtitle = "'+sub+'"') if sub else ''} tagline = ##f }}
#(set-global-staff-size 22)
\\paper {{ #(set-paper-size "a4") top-margin = 14 bottom-margin = 14 left-margin = 16 right-margin = 16 }}
melody = {{ \\clef "treble" \\key {lykey} \\time {meter} \\tempo "{tempo}" {mel} \\bar "|." }}
harm = \\chordmode {{ {' '.join(prog)} }}
\\score {{ << \\new ChordNames {{ \\set chordChanges = ##t \\harm }} \\new Staff {{ \\melody }} >> \\layout {{ indent = 0 }} }}
'''
    ly = os.path.join(out, fname + '.ly')
    open(ly,'w').write(src)
    subprocess.run(['lilypond','-s','-o',os.path.join(out, fname), ly], check=True)

def tab_piece(fname, title, composer, bars, seed):
    rng = random.Random(seed)
    notes = []
    # E-Moll-Pentatonik, zwei Lagen
    pent = ["e","g","a","b","d'","e'","g'","a'"]
    for b in range(bars):
        pat = rng.choice([[8]*8,[4,8,8,4,4],[8,8,4,8,8,4],[16,16,8,4,4,4]]) if b % 4 != 3 else [2,2]
        for d in pat:
            notes.append(rng.choice(pent) + str(d))
        notes.append('|')
    mus = ' '.join(notes)
    src = f'''\\version "2.24.0"
\\header {{ title = "{title}" composer = "{composer}" subtitle = "Gitarre" tagline = ##f }}
#(set-global-staff-size 22)
\\paper {{ #(set-paper-size "a4") top-margin = 14 bottom-margin = 14 left-margin = 16 right-margin = 16 }}
mus = {{ \\key e \\minor \\time 4/4 \\tempo "Shuffle" 4 = 96 {mus} \\bar "|." }}
\\score {{ << \\new Staff {{ \\clef "treble_8" \\mus }} \\new TabStaff {{ \\mus }} >> \\layout {{ indent = 0 }} }}
'''
    ly = os.path.join(out, fname + '.ly')
    open(ly,'w').write(src)
    subprocess.run(['lilypond','-s','-o',os.path.join(out, fname), ly], check=True)

piece('Morgenlicht', 'Morgenlicht', 'Lena Brunner', 'G', '4/4', 56, 11, 'Ruhig')
piece('Hoffnung_G', 'Hoffnung', 'Daniel Frei', 'G', '4/4', 48, 22, 'Getragen')
piece('Hoffnung_A', 'Hoffnung', 'Daniel Frei', 'A', '4/4', 48, 22, 'Getragen')
piece('Abend_am_See', 'Abend am See', 'Marco Steiner', 'D', '3/4', 64, 33, 'Walzer')
piece('Kleine_Romanze', 'Kleine Romanze', 'Sara Keller', 'Em', '4/4', 48, 44, 'Andante')
piece('Etuede_3', 'Etüde Nr. 3', 'Jonas Graf', 'Am', '3/4', 64, 55, 'Moderato')
piece('Lichtblick', 'Lichtblick', 'Lena Brunner', 'F', '4/4', 56, 66, 'Fröhlich')
piece('Sonntagslied', 'Sonntagslied', 'Daniel Frei', 'C', '4/4', 48, 77, 'Feierlich')
piece('Nach_Hause', 'Nach Hause', 'Marco Steiner', 'D', '4/4', 56, 88, 'Mit Schwung')
tab_piece('Blues_in_E', 'Shuffle in E', 'Übung', 24, 99)
