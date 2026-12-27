local MOD = SMODS.current_mod
local cfg = MOD.config
if cfg.t_small == nil then cfg.t_small = 3 end
if cfg.t_big == nil then cfg.t_big = 20 end
if cfg.t_huge == nil then cfg.t_huge = 1000 end
if cfg.t_golden == nil then cfg.t_golden = 1000000 end

local XM = {}
ChristmasDeck = XM

local DECK = 'b_ntgxm_christmas'
local SIZES = {
    { key = 'small', name = 'Small', col = HEX('D8343C') },
    { key = 'big', name = 'Big', col = HEX('2F9E4F') },
    { key = 'huge', name = 'Huge', col = HEX('E0A52E') },
    { key = 'golden', name = 'Golden', col = HEX('F2C94C') },
}
XM.SIZES = SIZES
local NO_GIFT_VOUCHERS = { v_hieroglyph = true, v_petroglyph = true }

XM.GIFTS = {
    small = {
        { w = 25, id = 'money', amt = 10 },
        { w = 25, id = 'cons', set = 'Tarot', n = 2 },
        { w = 25, id = 'levels', n = 2 },
        { w = 25, id = 'joker', rarity = 'Common' },
    },
    big = {
        { w = 25, id = 'money', amt = 20 },
        { w = 25, id = 'joker', rarity = 'Uncommon' },
        { w = 25, id = 'cons', set = 'Spectral', n = 2 },
        { w = 25, id = 'voucher', n = 1 },
    },
    huge = {
        { w = 30, id = 'joker', rarity = 'Rare' },
        { w = 20, id = 'voucher', n = 2 },
        { w = 20, id = 'money', amt = 40 },
        { w = 20, id = 'negative' },
        { w = 10, id = 'soul' },
    },
    golden = {
        { w = 100, id = 'pick' },
    },
}

local function log(msg) sendInfoMessage(msg, 'ChristmasDeck') end

function XM.on_deck()
    return G.GAME and G.GAME.selected_back and G.GAME.selected_back.effect and G.GAME.selected_back.effect.center
        and G.GAME.selected_back.effect.center.key == DECK
end

function XM.thresholds()
    return { cfg.t_small, cfg.t_big, cfg.t_huge, cfg.t_golden }
end

function XM.size_for(ratio)
    local t = XM.thresholds()
    local s = nil
    for i = 1, 4 do
        if ratio and ratio >= t[i] then s = i end
    end
    return s
end

local function fmt_ratio(r)
    if not r or r <= 0 then return '0x' end
    if r == math.huge or r ~= r then return 'naneinf' end
    if r < 100 then return string.format('%.1fx', math.floor(r * 10) / 10) end
    if r < 1e6 then return number_format(math.floor(r)) .. 'x' end
    return number_format(r) .. 'x'
end
XM.fmt_ratio = fmt_ratio

local function fmt_t(n)
    if n >= 1000 then return number_format(n) end
    return tostring(n)
end

SMODS.Atlas { key = 'presents', path = 'ntgxm_presents.png', px = 71, py = 95 }
SMODS.Atlas { key = 'back', path = 'ntgxm_back.png', px = 71, py = 95 }

for i, s in ipairs(SIZES) do
    SMODS.Joker {
        key = 'present_' .. s.key,
        atlas = 'presents', pos = { x = i - 1, y = 0 },
        rarity = 1, cost = 0, unlocked = true, discovered = true, no_collection = true,
        blueprint_compat = false, eternal_compat = false, perishable_compat = false,
        in_pool = function() return false end,
        loc_txt = { name = s.name .. ' Present', text = { 'A Christmas present' } },
    }
end

SMODS.Back {
    key = 'christmas', atlas = 'back', pos = { x = 0, y = 0 },
    unlocked = true, discovered = true,
    loc_txt = {
        name = 'Christmas Deck',
        text = {
            'Beat a blind with a hand that',
            'scores {C:attention}#4#x{} what it needs',
            'to get a {C:red}Present{}',
            'Bigger hands, bigger Presents',
            '{C:inactive}(#1#x, #2#x, #3#x)',
        },
    },
    loc_vars = function(self, info_queue, back)
        return { vars = { fmt_t(cfg.t_big), fmt_t(cfg.t_huge), fmt_t(cfg.t_golden), fmt_t(cfg.t_small) } }
    end,
    calculate = function(self, back, context)
        if context.setting_blind then
            G.GAME.ntgxm_best = 0
            G.GAME.ntgxm_done = false
        end
        if context.end_of_round and not context.game_over and G.GAME.ntgxm_done == false then
            G.GAME.ntgxm_done = true
            local best = G.GAME.ntgxm_best or 0
            G.GAME.ntgxm_best = nil
            local s = XM.size_for(best)
            local b = G.GAME.blind and G.GAME.blind.config and G.GAME.blind.config.blind and G.GAME.blind.config.blind.key
            if s then
                XM.award(s, best, b)
            else
                log(('No present: ante %s %s best %s'):format(tostring(G.GAME.round_resets.ante), tostring(b), fmt_ratio(best)))
            end
        end
    end,
}

local function plain(n)
    if type(n) == 'number' or n == nil then return n end
    if type(to_number) == 'function' then n = to_number(n) end
    if type(n) ~= 'number' then return math.huge end
    return n
end

function XM.ratio(amt, req)
    local a, q = plain(amt), plain(req)
    if not a or not q or q <= 0 then return nil end
    local r = a / q
    if (a == math.huge or q == math.huge) and (type(amt) ~= 'number' or type(req) ~= 'number') then
        r = plain(amt / req)
    end
    if r ~= r then r = math.huge end
    return r
end

local high_score_ref = check_and_set_high_score
function check_and_set_high_score(score, amt)
    if score == 'hand' and XM.on_deck() and G.GAME.ntgxm_best and G.GAME.blind then
        local r = XM.ratio(amt, G.GAME.blind.chips)
        if r and r > G.GAME.ntgxm_best then G.GAME.ntgxm_best = r end
    end
    return high_score_ref(score, amt)
end

local function pick_weighted(list, seed)
    local total = 0
    for _, g in ipairs(list) do total = total + g.w end
    local roll = pseudorandom(seed) * total
    for _, g in ipairs(list) do
        roll = roll - g.w
        if roll <= 0 then return g end
    end
    return list[#list]
end

function XM.most_played()
    local hand, tally = nil, -1
    for _, v in ipairs(G.handlist) do
        if G.GAME.hands[v].visible and G.GAME.hands[v].played > tally then
            hand, tally = v, G.GAME.hands[v].played
        end
    end
    return hand or 'High Card'
end

local function edition_targets()
    local t = {}
    for _, c in ipairs(G.jokers and G.jokers.cards or {}) do
        if not c.edition then t[#t + 1] = c end
    end
    return t
end

local function voucher_pool()
    local pool = get_current_pool('Voucher')
    local spawn = G.GAME.current_round and G.GAME.current_round.voucher and G.GAME.current_round.voucher.spawn or {}
    local out = {}
    for _, k in ipairs(pool or {}) do
        if k ~= 'UNAVAILABLE' and G.P_CENTERS[k] and not G.GAME.used_vouchers[k] and not spawn[k] and not NO_GIFT_VOUCHERS[k] then
            out[#out + 1] = k
        end
    end
    return out
end

function XM.pick_pool()
    local out = {}
    for _, c in ipairs(G.P_CENTER_POOLS.Joker or {}) do
        local owned = G.GAME.used_jokers[c.key] and not SMODS.showman(c.key)
        if not owned and not c.no_collection and not (G.GAME.banned_keys and G.GAME.banned_keys[c.key]) then
            out[#out + 1] = c
        end
    end
    return out
end

function XM.roll(size_index)
    local s = SIZES[size_index]
    local list = XM.GIFTS[s.key]
    local g = pick_weighted(list, 'ntgxm_gift_' .. s.key)
    if g.id == 'negative' and #edition_targets() == 0 then
        local rest = {}
        for _, x in ipairs(list) do if x.id ~= 'negative' then rest[#rest + 1] = x end end
        g = pick_weighted(rest, 'ntgxm_gift_reroll')
    end
    return g
end

function XM.fits(card)
    if card.edition and card.edition.negative then return true end
    if card.ability.set == 'Joker' then
        return #G.jokers.cards < G.jokers.config.card_limit
    end
    if card.ability.consumeable then
        return #G.consumeables.cards < G.consumeables.config.card_limit
    end
    return true
end

local function make_gift_area()
    local a = CardArea(0, 0, G.CARD_W, G.CARD_H,
        { card_limit = 100, type = 'joker', highlight_limit = 1, no_card_count = true, align_buttons = true })
    a.states.visible = false
    a.align_cards = function(self)
        local n = #self.cards
        for k, card in ipairs(self.cards) do
            if not card.states.drag.is then
                local off = (n - k) * 0.14
                card.T.x = self.T.x + 0.5 * (self.T.w - card.T.w) - off + card.shadow_parrallax.x / 30
                card.T.y = self.T.y + 0.5 * (self.T.h - card.T.h) - (card.highlighted and 0.25 or 0)
                card.T.r = 0
            end
            card.rank = k
        end
    end
    return a
end

function XM.place_gift_area()
    local a = G.ntgxm_gifts
    if not a or not G.deck then return end
    local d = G.deck
    local step = (d.config.deck_height or 0.15) / 52 * math.max(#d.cards - 1, 0)
    a.T.w = G.CARD_W
    a.T.h = G.CARD_H
    a.T.x = d.T.x + 0.5 * (d.T.w - a.T.w) + d.shadow_parrallax.x * step
    a.T.y = d.T.y + 0.5 * (d.T.h - a.T.h) + d.shadow_parrallax.y * step
end

local function card_name(card)
    local c = card.config and card.config.center
    if not c then return '?' end
    return localize { type = 'name_text', set = c.set, key = c.key } or c.key
end

function XM.deliver(card)
    if not card or card.REMOVED then return end
    if card.area then card.area:remove_card(card) end
    if XM.fits(card) then
        card:add_to_deck()
        if card.ability.set == 'Joker' then G.jokers:emplace(card) else G.consumeables:emplace(card) end
        log('Gift in: ' .. card.config.center.key)
    else
        G.ntgxm_gifts:emplace(card)
        log('Gift waits (no room): ' .. card.config.center.key)
    end
end

local function stage()
    if XM.stage and not XM.stage.REMOVED then return XM.stage end
    XM.stage = CardArea(G.play.T.x, G.play.T.y, G.play.T.w, G.play.T.h, { card_limit = 10, type = 'play' })
    return XM.stage
end

local function tags_clear()
    for _, t in ipairs(XM.tags or {}) do pcall(t.remove, t) end
    XM.tags = {}
end

function XM.add_tag(card, text)
    XM.tags = XM.tags or {}
    XM.tags[#XM.tags + 1] = UIBox {
        definition = { n = G.UIT.ROOT, config = { align = 'cm', colour = G.C.CLEAR }, nodes = {
            { n = G.UIT.C, config = { align = 'cm', padding = 0.07, r = 0.1, colour = G.C.BLACK, emboss = 0.05 }, nodes = {
                { n = G.UIT.T, config = { text = text, scale = 0.36, colour = G.C.WHITE, shadow = true } },
            } },
        } },
        config = { align = 'bm', offset = { x = 0, y = 0.12 }, major = card, bond = 'Weak' },
    }
end

local function stage_clear()
    tags_clear()
    if XM.stage then
        for i = #XM.stage.cards, 1, -1 do
            local c = XM.stage.cards[i]
            XM.stage:remove_card(c)
            if not c.REMOVED then c:remove() end
        end
        XM.stage:remove()
        XM.stage = nil
    end
end

local REVEAL = 1.0

local function reveal_hold()
    local sf = G.SPEEDFACTOR or 1
    return math.max(REVEAL * sf - 0.1 * sf, 0)
end

local function text_at(card, text, col, hold)
    attention_text({ text = text, scale = 0.9, hold = hold or 1.6, major = card, backdrop_colour = col,
        align = 'tm', offset = { x = 0, y = -0.15 }, silent = true })
end

local function new_card(t)
    local center = t.key and G.P_CENTERS[t.key]
    t.area = (center and center.consumeable) and G.consumeables or ((t.set and t.set ~= 'Joker') and G.consumeables or G.jokers)
    t.key_append = t.key_append or 'ntgxm'
    t.skip_materialize = true
    local c = SMODS.create_card(t)
    stage():emplace(c)
    c:start_materialize()
    return c
end

function XM.record(size_key, gift_id)
    if not G.GAME then return end
    G.GAME.ntgxm_log = G.GAME.ntgxm_log or {}
    local t = G.GAME.ntgxm_log[size_key] or {}
    G.GAME.ntgxm_log[size_key] = t
    t[gift_id] = (t[gift_id] or 0) + 1
end

function XM.award(size_index, best, blind_key, forced)
    local s = SIZES[size_index]
    local g = forced or XM.roll(size_index)
    XM.count = (XM.count or 0) + 1
    XM.record(s.key, g.id)
    XM.last = { size = s.key, gift = g.id, best = best }
    log(('Present: %s at ante %s %s best %s gift %s'):format(s.name, tostring(G.GAME.round_resets.ante),
        tostring(blind_key), fmt_ratio(best), g.id .. (g.amt and (' $' .. g.amt) or '') .. (g.set and (' ' .. g.set) or '')
        .. (g.rarity and (' ' .. g.rarity) or '')))
    local box
    G.E_MANAGER:add_event(Event({ func = function()
        box = Card(G.play.T.x + G.play.T.w / 2 - G.CARD_W / 2, G.play.T.y, G.CARD_W, G.CARD_H, G.P_CARDS.empty,
            G.P_CENTERS['j_ntgxm_present_' .. s.key], { bypass_discovery_center = true, bypass_discovery_ui = true })
        stage():emplace(box)
        box:start_materialize()
        play_sound('card1')
        text_at(box, string.upper(s.name) .. ' PRESENT!', s.col, 1.4)
        return true end }))
    G.E_MANAGER:add_event(Event({ trigger = 'after', delay = 0.6, func = function()
        box:juice_up(0.6, 0.4)
        play_sound('generic1', 1.3)
        return true end }))
    G.E_MANAGER:add_event(Event({ trigger = 'after', delay = 0.5, func = function()
        play_sound('tarot1', 1.1)
        box:start_dissolve({ s.col, G.C.WHITE }, true, 0.8)
        return true end }))
    G.E_MANAGER:add_event(Event({ trigger = 'after', delay = 0.35, func = function()
        XM.open(g, s)
        return true end }))
    local show_voucher = g.id == 'voucher'
    G.E_MANAGER:add_event(Event({ trigger = 'after', delay = REVEAL, timer = 'REAL', func = function()
        for i = #(XM.stage and XM.stage.cards or {}), 1, -1 do
            local c = XM.stage.cards[i]
            if c ~= box and not c.ntgxm_keep then XM.deliver(c) elseif c.ntgxm_keep then c:start_dissolve() end
        end
        return true end }))
    G.E_MANAGER:add_event(Event({ trigger = 'after', delay = show_voucher and 0.9 or 0.4, func = function()
        stage_clear()
        return true end }))
end

function XM.open(g, s)
    if g.id == 'money' then
        ease_dollars(g.amt)
        attention_text({ text = '+$' .. g.amt, scale = 1.1, hold = reveal_hold(), major = G.play, backdrop_colour = G.C.MONEY,
            align = 'cm', offset = { x = 0, y = 0 }, silent = true })
        play_sound('coin1')
    elseif g.id == 'cons' then
        for _ = 1, g.n do new_card({ set = g.set }) end
    elseif g.id == 'joker' then
        new_card({ set = 'Joker', rarity = g.rarity })
    elseif g.id == 'soul' then
        new_card({ key = 'c_soul' })
    elseif g.id == 'pick' then
        G.GAME.ntgxm_pick = (G.GAME.ntgxm_pick or 0) + 1
        XM.open_picker()
    elseif g.id == 'levels' then
        local hand = XM.most_played()
        attention_text({ text = '+' .. g.n .. ' levels', scale = 1.0, hold = reveal_hold(), major = G.play,
            backdrop_colour = G.C.SECONDARY_SET.Planet, align = 'cm', offset = { x = 0, y = 0 }, silent = true })
        update_hand_text({ sound = 'button', volume = 0.7, pitch = 0.8, delay = 0.3 },
            { handname = localize(hand, 'poker_hands'), chips = G.GAME.hands[hand].chips, mult = G.GAME.hands[hand].mult,
                level = G.GAME.hands[hand].level })
        level_up_hand(nil, hand, false, g.n)
        update_hand_text({ sound = 'button', volume = 0.7, pitch = 1.1, delay = 0 },
            { mult = 0, chips = 0, handname = '', level = '' })
        log('Levels: ' .. hand .. ' +' .. g.n)
    elseif g.id == 'negative' then
        local t = edition_targets()
        if #t > 0 then
            local target = pseudorandom_element(t, pseudoseed('ntgxm_neg'))
            target:set_edition({ negative = true }, true)
            target:juice_up(0.6, 0.5)
            log('Negative: ' .. target.config.center.key)
        end
    elseif g.id == 'voucher' then
        local missing = 0
        for i = 1, g.n do
            local pool = voucher_pool()
            if #pool == 0 then
                missing = missing + 1
            else
                local key = pseudorandom_element(pool, pseudoseed('ntgxm_voucher'))
                local v = new_card({ key = key })
                v.ntgxm_keep = true
                G.GAME.used_vouchers[key] = true
                discover_card(G.P_CENTERS[key])
                v:apply_to_run()
                log('Voucher: ' .. key)
                XM.add_tag(v, localize({ type = 'name_text', set = 'Voucher', key = key }) or key)
            end
        end
        if missing > 0 then
            ease_dollars(10 * missing)
            log('No voucher left: +$' .. (10 * missing))
        end
    end
end

MOD.custom_card_areas = function(game)
    game.ntgxm_gifts = make_gift_area()
end

local start_ref = Game.start_run
function Game:start_run(args)
    if G.ntgxm_gifts then pcall(G.ntgxm_gifts.remove, G.ntgxm_gifts) end
    G.ntgxm_gifts = nil
    XM.wait_label_remove()
    stage_clear()
    local r = start_ref(self, args)
    if not G.ntgxm_gifts then G.ntgxm_gifts = make_gift_area() end
    if G.load_ntgxm_gifts then G.ntgxm_gifts:load(G.load_ntgxm_gifts) end
    G.load_ntgxm_gifts = nil
    XM.place_gift_area()
    if XM.on_deck() then
        log(('Run start: thresholds %s/%s/%s/%s waiting=%d'):format(fmt_t(cfg.t_small), fmt_t(cfg.t_big),
            fmt_t(cfg.t_huge), fmt_t(cfg.t_golden), #G.ntgxm_gifts.cards))
    end
    return r
end

local buttons_ref = G.UIDEF.use_and_sell_buttons
function G.UIDEF.use_and_sell_buttons(card)
    if G.ntgxm_gifts and card.area == G.ntgxm_gifts then
        local was = card.ability.consumeable
        card.ability.consumeable = nil
        local ok, r = pcall(buttons_ref, card)
        card.ability.consumeable = was
        if ok then return r end
        error(r, 0)
    end
    return buttons_ref(card)
end

local sell_ref = Card.sell_card
function Card:sell_card()
    if G.ntgxm_gifts and self.area == G.ntgxm_gifts then
        log('Waiting gift sold: ' .. self.config.center.key .. ' for $' .. tostring(self.sell_cost))
    end
    return sell_ref(self)
end

local function safe_state()
    local s = G.STATE
    return s == G.STATES.SHOP or s == G.STATES.BLIND_SELECT or s == G.STATES.SELECTING_HAND
end

function XM.wait_label_remove()
    if XM.wait_label then
        pcall(XM.wait_label.remove, XM.wait_label)
        XM.wait_label = nil
    end
end

function XM.wait_label_show()
    if XM.wait_label or not G.ntgxm_gifts then return end
    XM.wait_label = UIBox {
        definition = { n = G.UIT.ROOT, config = { align = 'cm', colour = G.C.CLEAR }, nodes = {
            { n = G.UIT.C, config = { align = 'cm', padding = 0.06, r = 0.08, colour = G.C.BLACK, emboss = 0.05 }, nodes = {
                { n = G.UIT.T, config = { text = 'Waiting for room', scale = 0.3, colour = G.C.WHITE, shadow = true } },
            } },
        } },
        config = { align = 'tm', offset = { x = 0, y = -0.24 }, major = G.ntgxm_gifts, bond = 'Weak' },
    }
end

local upd_ref = Game.update
function Game:update(dt)
    upd_ref(self, dt)
    if G.STAGE ~= G.STAGES.RUN or not G.GAME then
        XM.wait_label_remove()
        return
    end
    local a = G.ntgxm_gifts
    if a then
        XM.place_gift_area()
        a.states.visible = #a.cards > 0
        if #a.cards > 0 then XM.wait_label_show() else XM.wait_label_remove() end
        if #a.cards > 0 and safe_state() and not G.CONTROLLER.locked and not (G.play and #G.play.cards > 0) then
            for _, c in ipairs(a.cards) do
                if not c.highlighted and XM.fits(c) then
                    a:remove_card(c)
                    c:add_to_deck()
                    if c.ability.set == 'Joker' then G.jokers:emplace(c) else G.consumeables:emplace(c) end
                    log('Waiting gift moved in: ' .. c.config.center.key)
                    break
                end
            end
        end
    end
end

local OPTS = {
    t_small = { 2, 3, 5 },
    t_big = { 5, 10, 20, 50 },
    t_huge = { 100, 1000, 10000 },
    t_golden = { 10000, 100000, 1000000 },
}
local function opt_strings(k)
    local o = {}
    for i, v in ipairs(OPTS[k]) do o[i] = fmt_t(v) .. 'x' end
    return o
end
local function opt_index(k)
    for i, v in ipairs(OPTS[k]) do if v == cfg[k] then return i end end
    return 1
end
for k in pairs(OPTS) do
    G.FUNCS['ntgxm_' .. k] = function(args) cfg[k] = OPTS[k][args.to_key] end
end

MOD.config_tab = function()
    local function row(node) return { n = G.UIT.R, config = { align = 'cm', padding = 0.05 }, nodes = { node } } end
    local function cyc(label, k, col)
        return row(create_option_cycle({ label = label, options = opt_strings(k), current_option = opt_index(k),
            opt_callback = 'ntgxm_' .. k, w = 3, scale = 0.8, colour = col }))
    end
    return {
        n = G.UIT.ROOT, config = { align = 'cm', padding = 0.1, colour = G.C.CLEAR },
        nodes = {
            row({ n = G.UIT.T, config = { text = 'Hand needed vs the blind', scale = 0.36, colour = G.C.UI.TEXT_LIGHT } }),
            cyc('Small Present', 't_small', SIZES[1].col),
            cyc('Big Present', 't_big', SIZES[2].col),
            cyc('Huge Present', 't_huge', SIZES[3].col),
            cyc('Golden Present', 't_golden', SIZES[4].col),
        },
    }
end

local function gift_label(g)
    if g.id == 'money' then return 'Money +$' .. g.amt end
    if g.id == 'cons' then return g.n .. ' ' .. g.set .. ' cards' end
    if g.id == 'levels' then return '+' .. g.n .. ' hand levels' end
    if g.id == 'joker' then return g.rarity .. ' Joker' end
    if g.id == 'voucher' then return g.n == 1 and 'Free Voucher' or (g.n .. ' free Vouchers') end
    if g.id == 'negative' then return 'Joker made Negative' end
    if g.id == 'soul' then return 'The Soul' end
    if g.id == 'pick' then return 'Negative Joker (your pick)' end
    return g.id
end

local function txt(text, scale, col)
    return { n = G.UIT.T, config = { text = text, scale = scale, colour = col, shadow = true } }
end

local function tier_box(i)
    local s = SIZES[i]
    local counts = (G.GAME.ntgxm_log or {})[s.key] or {}
    local total = 0
    for _, v in pairs(counts) do total = total + v end
    local rows = {
        { n = G.UIT.R, config = { align = 'cm', padding = 0.03 }, nodes = {
            txt(s.name .. ' Present', 0.5, s.col),
            txt('  x' .. total, 0.5, total > 0 and G.C.WHITE or G.C.UI.TEXT_INACTIVE),
        } },
        { n = G.UIT.R, config = { align = 'cm', padding = 0.02 }, nodes = {
            txt(fmt_t(XM.thresholds()[i]) .. 'x the blind or more', 0.3, G.C.UI.TEXT_INACTIVE),
        } },
        { n = G.UIT.R, config = { align = 'cm', minh = 0.12 }, nodes = {} },
    }
    for _, g in ipairs(XM.GIFTS[s.key]) do
        local c = counts[g.id] or 0
        local col = c > 0 and G.C.WHITE or G.C.UI.TEXT_INACTIVE
        rows[#rows + 1] = { n = G.UIT.R, config = { align = 'cm', padding = 0.03 }, nodes = {
            { n = G.UIT.C, config = { align = 'cl', minw = 3.3 }, nodes = { txt(gift_label(g), 0.4, col) } },
            { n = G.UIT.C, config = { align = 'cr', minw = 0.8 }, nodes = { txt('x' .. c, 0.4, col) } },
        } }
    end
    return { n = G.UIT.C, config = { align = 'tm', padding = 0.15, r = 0.1, colour = G.C.BLACK, emboss = 0.05,
        minw = 4.8, minh = 3.4 }, nodes = rows }
end

function XM.presents_tab()
    return { n = G.UIT.ROOT, config = { align = 'cm', padding = 0.15, colour = G.C.CLEAR }, nodes = {
        { n = G.UIT.R, config = { align = 'cm', padding = 0.15 }, nodes = { tier_box(1), tier_box(2) } },
        { n = G.UIT.R, config = { align = 'cm', padding = 0.15 }, nodes = { tier_box(3), tier_box(4) } },
    } }
end

local run_info_ref = G.UIDEF.run_info
function G.UIDEF.run_info()
    if not XM.on_deck() then return run_info_ref() end
    local tabs_ref = create_tabs
    create_tabs = function(args)
        if args and args.tabs then
            args.tabs[#args.tabs + 1] = { label = 'Presents', tab_definition_function = XM.presents_tab }
        end
        return tabs_ref(args)
    end
    local ok, r = pcall(run_info_ref)
    create_tabs = tabs_ref
    if not ok then error(r, 0) end
    return r
end

local PICK_PER_ROW, PICK_ROWS = 5, 3

function XM.pick_page(page)
    if not XM.pick_areas then return end
    local per_page = PICK_PER_ROW * PICK_ROWS
    for j, area in ipairs(XM.pick_areas) do
        for i = #area.cards, 1, -1 do
            local c = area:remove_card(area.cards[i])
            c:remove()
        end
        for i = 1, PICK_PER_ROW do
            local center = XM.pick_list[(page - 1) * per_page + (j - 1) * PICK_PER_ROW + i]
            if not center then break end
            local card = Card(area.T.x + area.T.w / 2, area.T.y, G.CARD_W, G.CARD_H, G.P_CARDS.empty, center,
                { bypass_discovery_center = true, bypass_discovery_ui = true })
            card.click = XM.pick_click
            area:emplace(card)
        end
    end
end

XM.pick_query = { text = '' }
XM.pick_ui = { page = 1, page_text = '' }

local function pick_pages()
    return math.max(1, math.ceil(#XM.pick_list / (PICK_PER_ROW * PICK_ROWS)))
end

local function pick_show(page)
    local pages = pick_pages()
    XM.pick_ui.page = math.max(1, math.min(page, pages))
    if #XM.pick_list == 0 then
        XM.pick_ui.page_text = 'No Jokers match'
    else
        XM.pick_ui.page_text = 'Page ' .. XM.pick_ui.page .. '/' .. pages .. '  (' .. #XM.pick_list .. ')'
    end
    XM.pick_page(XM.pick_ui.page)
end

function XM.pick_filter()
    local q = string.lower(XM.pick_query.text or ''):gsub('[^%w ]', ''):gsub('^%s+', ''):gsub('%s+$', '')
    XM.pick_last_query = XM.pick_query.text
    local out = {}
    for _, c in ipairs(XM.pick_all or {}) do
        if q == '' or string.find(XM.pick_names[c.key] or '', q, 1, true) then out[#out + 1] = c end
    end
    XM.pick_list = out
    pick_show(1)
end

G.FUNCS.ntgxm_pick_prev = function()
    if not XM.pick_areas then return end
    local pages = pick_pages()
    pick_show(XM.pick_ui.page <= 1 and pages or XM.pick_ui.page - 1)
end

G.FUNCS.ntgxm_pick_next = function()
    if not XM.pick_areas then return end
    local pages = pick_pages()
    pick_show(XM.pick_ui.page >= pages and 1 or XM.pick_ui.page + 1)
end

local function pick_button(label, func)
    return { n = G.UIT.C, config = { align = 'cm', minw = 0.8, minh = 0.6, r = 0.1, padding = 0.05, colour = G.C.RED,
        button = func, hover = true, shadow = true }, nodes = {
        { n = G.UIT.T, config = { text = label, scale = 0.5, colour = G.C.WHITE, shadow = true } } } }
end

function XM.picker_def()
    XM.pick_all = XM.pick_pool()
    XM.pick_names = {}
    for _, c in ipairs(XM.pick_all) do
        local ok, name = pcall(localize, { type = 'name_text', set = 'Joker', key = c.key })
        XM.pick_names[c.key] = string.lower((ok and type(name) == 'string' and name ~= 'ERROR') and name or c.key):gsub('[^%w ]', '')
    end
    XM.pick_query.text = ''
    XM.pick_last_query = ''
    XM.pick_list = XM.pick_all
    XM.pick_areas = {}
    local rows = {}
    for j = 1, PICK_ROWS do
        XM.pick_areas[j] = CardArea(G.ROOM.T.x + 0.2 * G.ROOM.T.w / 2, G.ROOM.T.h, (PICK_PER_ROW + 0.25) * G.CARD_W,
            0.95 * G.CARD_H, { card_limit = PICK_PER_ROW, type = 'title', highlight_limit = 0, collection = true })
        rows[j] = { n = G.UIT.R, config = { align = 'cm', padding = 0.07, no_fill = true }, nodes = {
            { n = G.UIT.O, config = { object = XM.pick_areas[j] } } } }
    end
    pick_show(1)
    return create_UIBox_generic_options({ no_back = true, contents = {
        { n = G.UIT.R, config = { align = 'cm', padding = 0.05 }, nodes = {
            { n = G.UIT.C, config = { align = 'cm', padding = 0.05 }, nodes = {
                { n = G.UIT.R, config = { align = 'cm' }, nodes = {
                    { n = G.UIT.T, config = { text = 'GOLDEN PRESENT', scale = 0.55, colour = SIZES[4].col, shadow = true } } } },
                { n = G.UIT.R, config = { align = 'cm' }, nodes = {
                    { n = G.UIT.T, config = { text = 'Pick any Joker. It comes Negative.', scale = 0.32, colour = G.C.WHITE, shadow = true } } } },
            } },
            { n = G.UIT.C, config = { align = 'cm', minw = 0.4 }, nodes = {} },
            create_text_input({ w = 4.5, max_length = 16, prompt_text = 'Search Jokers', ref_table = XM.pick_query,
                ref_value = 'text', extended_corpus = true, id = 'ntgxm_search', callback = function() XM.pick_filter() end }),
        } },
        { n = G.UIT.R, config = { align = 'cm', r = 0.1, colour = G.C.BLACK, emboss = 0.05 }, nodes = rows },
        { n = G.UIT.R, config = { align = 'cm', padding = 0.05 }, nodes = {
            pick_button('<', 'ntgxm_pick_prev'),
            { n = G.UIT.C, config = { align = 'cm', minw = 3.6 }, nodes = {
                { n = G.UIT.T, config = { ref_table = XM.pick_ui, ref_value = 'page_text', scale = 0.4, colour = G.C.WHITE, shadow = true } } } },
            pick_button('>', 'ntgxm_pick_next'),
        } },
    } })
end

function XM.open_picker()
    if (G.GAME.ntgxm_pick or 0) <= 0 then return end
    G.SETTINGS.paused = true
    G.FUNCS.overlay_menu({ definition = XM.picker_def(), config = { no_esc = true } })
    XM.picker_open = true
    log('Golden pick opened: ' .. #XM.pick_list .. ' Jokers')
end

function XM.pick_click(card)
    if not XM.picker_open or not card.config.center then return end
    local key = card.config.center.key
    XM.picker_open = false
    XM.pick_areas = nil
    G.CONTROLLER.text_input_hook = nil
    G.FUNCS.exit_overlay_menu()
    G.GAME.ntgxm_pick = math.max((G.GAME.ntgxm_pick or 1) - 1, 0)
    local c = SMODS.create_card({ key = key, area = G.jokers, key_append = 'ntgxm', no_edition = true })
    c:set_edition({ negative = true }, true)
    c:add_to_deck()
    G.jokers:emplace(c)
    c:start_materialize()
    discover_card(G.P_CENTERS[key])
    play_sound('negative', 1.2, 0.6)
    log('Golden pick: ' .. key)
end

local pick_upd_ref = Game.update
function Game:update(dt)
    pick_upd_ref(self, dt)
    if G.STAGE == G.STAGES.RUN and G.GAME and (G.GAME.ntgxm_pick or 0) > 0 and not G.OVERLAY_MENU
        and (G.STATE == G.STATES.SHOP or G.STATE == G.STATES.BLIND_SELECT or G.STATE == G.STATES.SELECTING_HAND)
        and not G.CONTROLLER.locked then
        XM.open_picker()
    end
    if XM.picker_open and not G.OVERLAY_MENU then XM.picker_open = false end
    if XM.picker_open and XM.pick_areas and XM.pick_query.text ~= XM.pick_last_query then XM.pick_filter() end
end
