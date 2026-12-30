#!/bin/sh
# =============================================================================
# Shadsun Divine Flow — tests/check_globals.sh (modèle Shadsun Gold Lens)
# Auteur : Tarak Ben Abda – décembre 2026
# FR : Liste les globales lues et écrites par le code de l'add-on (hors
#      bibliothèques) et échoue sur toute globale hors liste blanche.
# EN : Lists globals read/written by addon code; flags unknown ones.
# =============================================================================
ADDON="${1:-$(dirname "$0")/../ShadsunDivineFlow}"
ALLOW="C_CooldownViewer GetActionText UnitName GetNumBindings GetBinding GetMacroIndexByName GetMacroInfo GetNumMacros CreateMacro EditMacro PickupMacro MAX_CHARACTER_MACROS MAX_ACCOUNT_MACROS next UnitIsFriend IsInGroup UnitGUID UnitThreatSituation UnitDetailedThreatSituation UnitGroupRolesAssigned setmetatable CheckInteractDistance GetNumTalents GetTalentInfo hooksecurefunc STANDARD_TEXT_FONT issecretvalue GetSpellBaseCooldown RANGE_INDICATOR RegisterStateDriver UnregisterStateDriver GetActionInfo GetMacroSpell rawget unpack UnitAttackSpeed UnitHealthPercent SecureHandlerSetFrameRef GetFrameHandle tonumber _G C_Timer CreateFrame GameTooltip GetBindingAction GetBindingKey GetBindingName GetBindingText GetBuildInfo GetCVar GetCVarBool GetCurrentBindingSet GetLocale HideUIPanel InCombatLockdown IsAltKeyDown IsControlKeyDown IsShiftKeyDown LibStub ReloadUI SaveBindings SetBinding Settings SettingsPanel SlashCmdList UIParent UISpecialFrames PlaySound SOUNDKIT GetTime UnitClass UnitLevel UnitAffectingCombat UnitAura UnitCanAttack UnitClassification UnitCreatureType UnitExists UnitHealth UnitHealthMax UnitIsDead UnitIsDeadOrGhost UnitIsUnit UnitPower UnitPowerMax GetTalentTabInfo BOOKTYPE_SPELL C_Spell C_SpellBook C_UnitAuras Enum GetNumSpellTabs GetSpellBookItemInfo GetSpellBookItemName GetSpellCooldown GetSpellInfo GetSpellTabInfo GetSpellTexture IsPlayerSpell IsSpellInRange IsUsableSpell BINDING_HEADER_SHADSUNDIVINEFLOW SLASH_SHADSUNDIVINEFLOW1 SLASH_SHADSUNDIVINEFLOW2 ShadsunDivineFlowDB ShadsunDivineFlow_OnAddonCompartmentClick ShadsunDivineFlow_OnAddonCompartmentEnter ShadsunDivineFlow_OnAddonCompartmentLeave date debugstack ipairs math pairs pcall print select string table tinsert tostring type wipe"
STATUS=0
for f in "$ADDON"/Core/*.lua "$ADDON"/UI/*.lua "$ADDON"/Locale/*.lua; do
  for g in $(luac5.1 -l -p "$f" | grep -E "[GS]ETGLOBAL" | sed -E 's/.*; (.*)$/\1/' | sort -u); do
    case " $ALLOW " in *" $g "*) ;; *) echo "GLOBALE INCONNUE : $g dans $f"; STATUS=1 ;; esac
  done
done
echo "Globales écrites :"
for f in "$ADDON"/Core/*.lua "$ADDON"/UI/*.lua; do
  luac5.1 -l -p "$f" | grep -E "SETGLOBAL" | sed -E 's/.*; (.*)$/  \1/' | sed "s|\$| ($(basename "$f"))|"
done
[ $STATUS -eq 0 ] && echo "Résultat : aucune globale inconnue." || echo "Résultat : globales à vérifier."
exit $STATUS
