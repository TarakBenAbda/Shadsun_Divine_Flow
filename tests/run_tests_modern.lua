-- =============================================================================
-- Shadsun Divine Flow — tests/run_tests_modern.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Même suite que run_tests.lua, avec l'API moderne seulement (C_Spell,
--      C_UnitAuras), comme un client récent. Usage : lua5.1 run_tests_modern.lua
-- EN : Same suite with the modern API only.
-- =============================================================================
-- Variante : API moderne seulement (C_Spell, C_UnitAuras), comme un client récent
local HERE = (arg and arg[0] and arg[0]:match("^(.*[/\\])")) or "./"
local f = io.open(HERE .. "run_tests.lua"):read("*a")
f = f:gsub('    _G.GetSpellInfo = function%(s%)', [[
    _G.C_Spell = {
        GetSpellInfo = function(s) local n, _, ic, _, _, _, id = _G.GetSpellInfo(s); if n then return { name = n, iconID = ic, spellID = id } end end,
        GetSpellCooldown = function(s) local a, b = _G.GetSpellCooldown(s); return { startTime = a, duration = b, isEnabled = true, modRate = 1 } end,
        IsSpellUsable = function(s) return _G.IsUsableSpell(s) end,
        IsSpellInRange = function(s, u) local r = _G.IsSpellInRange(s, u); if r == nil then return nil end return r == 1 end,
        GetSpellTexture = function(s) return _G.GetSpellTexture(s) end,
    }
    _G.C_UnitAuras = { GetAuraDataByIndex = function(u, i, f) local n, ic, c, _, du, ex, src, _, _, id = _G.UnitAura(u, i, f); if n then return { name = n, icon = ic, applications = c, sourceUnit = src, spellId = id, duration = du, expirationTime = ex } end end }
    _G.GetSpellInfo = function(s)]], 1)
assert(loadstring(f))()
