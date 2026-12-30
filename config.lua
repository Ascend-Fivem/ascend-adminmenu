return {
    -- The rank each part of the menu asks for: mod, admin or god. Who has the right to every command has everything.
    permissions = {
        menu = 'admin',
        noclip = 'admin',
        invisible = 'admin',
        names = 'admin',
        blips = 'admin',
        weapons = 'admin',
        kill = 'admin',
        revive = 'admin',
        freeze = 'admin',
        spectate = 'admin',
        ['goto'] = 'admin',
        bring = 'admin',
        intovehicle = 'admin',
        inventory = 'admin',
        clothing = 'admin',
        kick = 'admin',
        ban = 'admin',
        weather = 'admin',
        time = 'admin',
        vehicles = 'admin',
        entities = 'admin',
        permissions = 'god',
        kickall = 'god',
    },

    -- A player whose game asks for something of this menu without ever having had the right to it has changed their game:
    -- true bans them, false only refuses.
    banCheaters = true,

    noclip = {
        speed = 12.0,     -- metres per second
        fastSpeed = 60.0, -- with Shift
    },

    names = {
        distance = 100.0, -- metres, 100 at most
        max = 32,         -- 32 at most
    },

    entityView = {
        distance = 25.0, -- metres, at the start
        max = 30,        -- texts on the screen, the closest first
    },

    maxAmmo = 1000, -- for /setammo

    -- key: its text in locales. name: the weather in GTA VI.
    weathers = {
        { key = 'extra_sunny', name = 'am_sunny', icon = 'sun' },
        { key = 'clear', name = 'am_clear', icon = 'sun' },
        { key = 'neutral', name = 'am_highpressure', icon = 'cloud-sun' },
        { key = 'smog', name = 'am_haze', icon = 'smog' },
        { key = 'foggy', name = 'am_fog', icon = 'smog' },
        { key = 'thick_fog', name = 'am_veryfoggy', icon = 'smog' },
        { key = 'overcast', name = 'overcast', icon = 'cloud' },
        { key = 'clouds', name = 'am_clouds', icon = 'cloud' },
        { key = 'clearing', name = 'am_mixed_heavy', icon = 'cloud-sun' },
        { key = 'drizzle', name = 'drizzle', icon = 'cloud-rain' },
        { key = 'rain', name = 'rain', icon = 'cloud-rain' },
        { key = 'heavy_rain', name = 'am_heavyrain', icon = 'cloud-showers-heavy' },
        { key = 'thunder', name = 'thunderstorm', icon = 'cloud-bolt' },
        { key = 'tropical_storm', name = 'am_tropical_storm', icon = 'wind' },
        { key = 'hurricane', name = 'hurricane', icon = 'hurricane' },
        { key = 'hail', name = 'hail', icon = 'cloud-meatball' },
        { key = 'sandstorm', name = 'sandstorm', icon = 'wind' },
    },
    weatherChange = 10, -- seconds from one weather to the other

    -- key: its text in locales.
    banLengths = {
        { key = 'onehour', seconds = 3600 },
        { key = 'sixhour', seconds = 21600 },
        { key = 'twelvehour', seconds = 43200 },
        { key = 'oneday', seconds = 86400 },
        { key = 'threeday', seconds = 259200 },
        { key = 'oneweek', seconds = 604800 },
        { key = 'onemonth', seconds = 2678400 },
        { key = 'threemonth', seconds = 8035200 },
        { key = 'sixmonth', seconds = 16070400 },
        { key = 'oneyear', seconds = 32140800 },
        { key = 'permanent', seconds = 0 },
    },
}
