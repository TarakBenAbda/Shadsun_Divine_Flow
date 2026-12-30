#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
===============================================================================
 Shadsun Divine Flow — contrôle des traductions de l'add-on
 Auteur : Tarak Ben Abda – décembre 2026
-------------------------------------------------------------------------------
 FR : Relève toutes les chaînes du code (Core, UI) qui ressemblent à un texte
      affiché et vérifie que chacune a sa traduction anglaise dans
      Locale/enUS.lua (table ns.EN), avec les mêmes paramètres %s / %d.
      Exclus : rapport de diagnostic (français, support), noms de sorts du
      catalogue (fournis par le client dans sa langue), identifiants.
      Usage : python3 check_traductions.py [--liste]
 EN : Every displayed-looking string must have an English translation.
===============================================================================
"""
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ADDON = os.path.join(HERE, "..", "ShadsunDivineFlow")
SKIP_FILES = {"Diagnostics.lua", "Recorder.lua"}
STR = r'"((?:[^"\\]|\\.)*)"'
FMT = re.compile(r"%[\d.]*[dsfx%]")
# Champs dont la valeur n'est pas affichée telle quelle / non-displayed fields
SKIP_FIELD = re.compile(r'\b(?:en|fr|id|spec|button|group)\s*=\s*$')
IGNORE = {"[combat] show; hide", "HARMFUL|RAID", "%.1f %s", "%.1f %s=%d", "(x?)", "Shadsun Divine Flow", "Divine Flow", "Echo of Command", "Écho d'autorité", "Undead", "Mort-vivant", "Demon", "Démon",
          "Bouton ", "Utilitaire ", "English", "Français", "<", ">", " · ", "  ",
          "/sdf", "/divineflow", "Tarak Ben Abda", "démon", "humanoïde", "SecureActionButtonTemplate,BackdropTemplate",
          "SecureHandlerAttributeTemplate,BackdropTemplate", "SecureHandlerClickTemplate,BackdropTemplate", "%.1f", "/cast [@target,help,nodead][@player] ", " (cible amicale ou toi)",
          "/cast [@player] ", "/cast [mod:shift,@target,help,nodead][@player] ", "%s : étape %d/%d (%s)", "aucun (dernier : %s, %s)",
          "autre enchaînement", "barre du jeu", "cible changée", "défaut", "délai dépassé", "fin du combat", "spécialisation changée", "échec de ", "mort", "envoi", "macro", "sorts", "talents",
          ", objectif ", "aucun (dernier : %s, %s%s)", "non atteint", "non vérifiable", "étape lancée hors conditions",
          "cible perdue", "/cancelaura", "/run", "/script", "/cancelaura [mod:shift] ", "/targetenemy [noharm][dead]", "[@mouseover,harm,nodead][harm,nodead] ", "[@mouseover,help,nodead][help,nodead][@player] ", "menace reprise", "sceau changé", "situation changée", "un autre tank a la cible"}
EXTRA = ["Bouton %d", "Utilitaire %d", "une erreur interne a été interceptée. Tapez /sdf diag pour le rapport."]


def displayed(s):
    if re.fullmatch(r"\d+\.\d+\.\d+(?:-[a-z0-9.]+)?", s):
        return False
    if s in IGNORE or not re.search(r"[A-Za-zÀ-ÿ]", s):
        return False
    if re.fullmatch(r"DF [A-Z][a-z]+", s):   # nom de macro dans le jeu : identifiant, volontairement fixe
        return False
    if s.startswith("|") or "\\" in s or s.startswith("Interface"):
        return False
    if re.fullmatch(r"[A-Za-z_][A-Za-z0-9_.:\-]*", s) and not re.search(r"[À-ÿ]", s):
        # un seul mot sans espace : identifiant, sauf mot français capitalisé connu
        return s in {"Taille", "Réglages", "Situation", "Spécialisation", "Barre", "Guidage", "Langue", "Boutons",
                     "Vindicte", "Protection", "Automatique", "Jamais", "Toujours", "Urgence", "Retirer", "Changer",
                     "Annuler", "Actualiser", "Général", "Raccourcis", "Situations", "Diagnostic", "aucune", "Ouverture", "Auto", "Apparence", "Redimensionner", "Déplacer", "Fermer", "Replacer"}
    if s.startswith("CLICK ") or s.startswith(":") or re.fullmatch(r"[A-Z_ ]+", s):
        return False
    if s.startswith("%") and len(s) < 4:
        return False
    return True


def strip_comments(src):
    out = []
    for line in src.split("\n"):
        i, q = 0, None
        while i < len(line):
            c = line[i]
            if q:
                if c == "\\":
                    i += 1
                elif c == q:
                    q = None
            elif c in "\"'":
                q = c
            elif line.startswith("--", i):
                line = line[:i]
                break
            i += 1
        out.append(line)
    return "\n".join(out)


def required():
    found = {}
    for d in ("Core", "UI"):
        for f in sorted(os.listdir(os.path.join(ADDON, d))):
            if f in SKIP_FILES or not f.endswith(".lua"):
                continue
            src = strip_comments(open(os.path.join(ADDON, d, f), encoding="utf-8").read())
            src = re.sub(r"\bL\(" + STR + r",\s*" + STR + r"\)", "", src)   # textes déjà appariés FR / EN (vérifiés dans english())
            src = re.sub(r"\[=\[.*?\]=\]", "", src, flags=re.S)       # extraits sécurisés
            # Lignes de l'enregistreur (journal en français, comme le diagnostic)
            # Recorder lines (French log, like the diagnostic)
            src = re.sub(r"(?:Recorder\.Log|Recorder\.Change|\blog)\([^\n]*", "", src)
            for m in re.finditer(STR, src):
                before = src[max(0, m.start() - 20):m.start()]
                if SKIP_FIELD.search(before):
                    continue
                if re.search(r"(?:print|Log|Error|Count|RegisterEvent|GetAttribute|SetAttribute|CreateFrame|LibStub|GetFrameRef|SetFrameRef|_G\[|find|gsub|match|HasScript|SetScript|HookScript)\(\s*\"?$|\.\.\s*$", before):
                    continue
                g = m.group(1)
                if displayed(g):
                    s = g.replace('\\"', '"').replace("\\n", "\n")
                    found.setdefault(s, d + "/" + f)
    for x in EXTRA:
        found.setdefault(x, "extra")
    return found


def english():
    en = {}
    pair = re.compile(r'\[\s*' + STR + r'\s*\]\s*=\s*' + STR)
    src = open(os.path.join(ADDON, "Locale", "enUS.lua"), encoding="utf-8").read()
    src += open(os.path.join(ADDON, "Locale", "enUS_guide.lua"), encoding="utf-8").read()
    for m in pair.finditer(src):
        en[m.group(1).replace('\\"', '"').replace("\\n", "\n")] = m.group(2).replace('\\"', '"').replace("\\n", "\n")
    return en


def inline_pairs():
    """Textes L("français", "English") de Core/Macros.lua et Core/Learn.lua : paramètres et doublons."""
    bad, seen = [], {}
    for f in ("Macros.lua", "Learn.lua"):
        src = strip_comments(open(os.path.join(ADDON, "Core", f), encoding="utf-8").read())
        n_calls = len(re.findall(r'\bL\("', src))
        pairs = re.findall(r"\bL\(" + STR + r",\s*" + STR + r"\)", src)
        if n_calls != len(pairs):
            bad.append("%s : %d appels L(), %d paires lues" % (f, n_calls, len(pairs)))
        for fr, en in pairs:
            if sorted(FMT.findall(fr)) != sorted(FMT.findall(en)) or not en.strip() or fr == en:
                bad.append(f + " : " + fr[:80])
            if seen.get(fr, en) != en:
                bad.append(f + " : deux traductions pour " + fr[:80])
            seen[fr] = en
    print("  Textes appariés (Macros, Apprendre) : %d" % len(seen))
    return bad


def main():
    req, en = required(), english()
    missing = sorted(s for s in req if s not in en)
    badfmt = sorted(s for s in req if s in en and sorted(FMT.findall(s)) != sorted(FMT.findall(en[s])))
    unused = sorted(s for s in en if s not in req)
    if "--liste" in sys.argv:
        for s in missing:
            print("%s\t%s" % (req[s], s.replace("\n", "\\n")))
        return 0
    inline = inline_pairs()
    for b in inline:
        print("        PAIRE : " + b)
    ok = not missing and not badfmt and not inline
    print("  %s  Traductions : %d textes affichés, %d sans anglais, %d avec des paramètres différents, %d entrées inutilisées"
          % ("OK  " if ok else "ÉCHEC", len(req), len(missing), len(badfmt), len(unused)))
    for s in (missing + badfmt)[:60]:
        print("        %s : %s" % (req[s], s.replace("\n", "\\n")[:110]))
    print("\nRésultat traductions : %s" % ("réussi" if ok else "échoué"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
