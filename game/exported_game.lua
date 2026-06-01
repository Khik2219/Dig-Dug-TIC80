do
local _ENV = _ENV
package.preload[ "middleclass" ] = function( ... ) local arg = _G.arg;
local middleclass = {
  _VERSION     = 'middleclass v4.1.1',
  _DESCRIPTION = 'Object Orientation for Lua',
  _URL         = 'https://github.com/kikito/middleclass',
  _LICENSE     = [[
    MIT LICENSE

    Copyright (c) 2011 Enrique García Cota

    Permission is hereby granted, free of charge, to any person obtaining a
    copy of this software and associated documentation files (the
    "Software"), to deal in the Software without restriction, including
    without limitation the rights to use, copy, modify, merge, publish,
    distribute, sublicense, and/or sell copies of the Software, and to
    permit persons to whom the Software is furnished to do so, subject to
    the following conditions:

    The above copyright notice and this permission notice shall be included
    in all copies or substantial portions of the Software.

    THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS
    OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
    MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
    IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY
    CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,
    TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE
    SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
  ]]
}

local function _createIndexWrapper(aClass, f)
  if f == nil then
    return aClass.__instanceDict
  elseif type(f) == "function" then
    return function(self, name)
      local value = aClass.__instanceDict[name]

      if value ~= nil then
        return value
      else
        return (f(self, name))
      end
    end
  else -- if  type(f) == "table" then
    return function(self, name)
      local value = aClass.__instanceDict[name]

      if value ~= nil then
        return value
      else
        return f[name]
      end
    end
  end
end

local function _propagateInstanceMethod(aClass, name, f)
  f = name == "__index" and _createIndexWrapper(aClass, f) or f
  aClass.__instanceDict[name] = f

  for subclass in pairs(aClass.subclasses) do
    if rawget(subclass.__declaredMethods, name) == nil then
      _propagateInstanceMethod(subclass, name, f)
    end
  end
end

local function _declareInstanceMethod(aClass, name, f)
  aClass.__declaredMethods[name] = f

  if f == nil and aClass.super then
    f = aClass.super.__instanceDict[name]
  end

  _propagateInstanceMethod(aClass, name, f)
end

local function _tostring(self) return "class " .. self.name end
local function _call(self, ...) return self:new(...) end

local function _createClass(name, super)
  local dict = {}
  dict.__index = dict

  local aClass = { name = name, super = super, static = {},
                   __instanceDict = dict, __declaredMethods = {},
                   subclasses = setmetatable({}, {__mode='k'})  }

  if super then
    setmetatable(aClass.static, {
      __index = function(_,k)
        local result = rawget(dict,k)
        if result == nil then
          return super.static[k]
        end
        return result
      end
    })
  else
    setmetatable(aClass.static, { __index = function(_,k) return rawget(dict,k) end })
  end

  setmetatable(aClass, { __index = aClass.static, __tostring = _tostring,
                         __call = _call, __newindex = _declareInstanceMethod })

  return aClass
end

local function _includeMixin(aClass, mixin)
  assert(type(mixin) == 'table', "mixin must be a table")

  for name,method in pairs(mixin) do
    if name ~= "included" and name ~= "static" then aClass[name] = method end
  end

  for name,method in pairs(mixin.static or {}) do
    aClass.static[name] = method
  end

  if type(mixin.included)=="function" then mixin:included(aClass) end
  return aClass
end

local DefaultMixin = {
  __tostring   = function(self) return "instance of " .. tostring(self.class) end,

  initialize   = function(self, ...) end,

  isInstanceOf = function(self, aClass)
    return type(aClass) == 'table'
       and type(self) == 'table'
       and (self.class == aClass
            or type(self.class) == 'table'
            and type(self.class.isSubclassOf) == 'function'
            and self.class:isSubclassOf(aClass))
  end,

  static = {
    allocate = function(self)
      assert(type(self) == 'table', "Make sure that you are using 'Class:allocate' instead of 'Class.allocate'")
      return setmetatable({ class = self }, self.__instanceDict)
    end,

    new = function(self, ...)
      assert(type(self) == 'table', "Make sure that you are using 'Class:new' instead of 'Class.new'")
      local instance = self:allocate()
      instance:initialize(...)
      return instance
    end,

    subclass = function(self, name)
      assert(type(self) == 'table', "Make sure that you are using 'Class:subclass' instead of 'Class.subclass'")
      assert(type(name) == "string", "You must provide a name(string) for your class")

      local subclass = _createClass(name, self)

      for methodName, f in pairs(self.__instanceDict) do
        if not (methodName == "__index" and type(f) == "table") then
          _propagateInstanceMethod(subclass, methodName, f)
        end
      end
      subclass.initialize = function(instance, ...) return self.initialize(instance, ...) end

      self.subclasses[subclass] = true
      self:subclassed(subclass)

      return subclass
    end,

    subclassed = function(self, other) end,

    isSubclassOf = function(self, other)
      return type(other)      == 'table' and
             type(self.super) == 'table' and
             ( self.super == other or self.super:isSubclassOf(other) )
    end,

    include = function(self, ...)
      assert(type(self) == 'table', "Make sure you that you are using 'Class:include' instead of 'Class.include'")
      for _,mixin in ipairs({...}) do _includeMixin(self, mixin) end
      return self
    end
  }
}

function middleclass.class(name, super)
  assert(type(name) == 'string', "A name (string) is needed for the new class")
  return super and super:subclass(name) or _includeMixin(_createClass(name), DefaultMixin)
end

setmetatable(middleclass, { __call = function(_, ...) return middleclass.class(...) end })

return middleclass
end
end

do
local _ENV = _ENV
package.preload[ "std.strict" ] = function( ... ) local arg = _G.arg;
--[[
 Strict variable declarations for Lua 5.1, 5.2, 5.3 & 5.4.
 Copyright (C) 2006-2023 std.strict authors
]]
--[[--
 Diagnose uses of undeclared variables.

 All variables(including functions!) must be "declared" through a regular
 assignment(even assigning `nil` will do) in a strict scope before being
 used anywhere or assigned to inside a nested scope.

 Use the callable returned by this module to interpose a strictness check
 proxy table to the given environment.   The callable runs `setfenv`
 appropriately in Lua 5.1 interpreters to ensure the semantic equivalence.

 @module std.strict
]]


local setfenv = rawget(_G, 'setfenv') or function() end
local debug_getinfo = debug.getinfo


-- Return callable objects.
-- @function callable
-- @param x an object or primitive
-- @return *x* if *x* can be called, otherwise `nil`
-- @usage
--   (callable(functable) or function()end)(args, ...)
local function callable(x)
   -- Careful here!
   -- Most versions of Lua don't recurse functables, so make sure you
   -- always put a real function in __call metamethods.  Consequently,
   -- no reason to recurse here.
   -- func=function() print 'called' end
   -- func() --> 'called'
   -- functable=setmetatable({}, {__call=func})
   -- functable() --> 'called'
   -- nested=setmetatable({}, {__call=function(self, ...) return functable(...)end})
   -- nested() -> 'called'
   -- notnested=setmetatable({}, {__call=functable})
   -- notnested()
   -- --> stdin:1: attempt to call global 'nested' (a table value)
   -- --> stack traceback:
   -- -->	stdin:1: in main chunk
   -- -->		[C]: in ?
   if type(x) == 'function' or (getmetatable(x) or {}).__call then
      return x
   end
end


-- Return named metamethod, if callable, otherwise `nil`.
-- @param x item to act on
-- @string n name of metamethod to look up
-- @treturn function|nil metamethod function, if callable, otherwise `nil`
local function getmetamethod(x, n)
   return callable((getmetatable(x) or {})[n])
end


-- Length of a string or table object without using any metamethod.
-- @function rawlen
-- @tparam string|table x object to act on
-- @treturn int raw length of *x*
-- @usage
--    --> 0
--    rawlen(setmetatable({}, {__len=function() return 42}))
local function rawlen(x)
   -- Lua 5.1 does not implement rawlen, and while # operator ignores
   -- __len metamethod, `nil` in sequence is handled inconsistently.
   if type(x) ~= 'table' then
      return #x
   end

   local n = #x
   for i = 1, n do
      if x[i] == nil then
         return i -1
      end
   end
   return n
end


-- Deterministic, functional version of core Lua `#` operator.
--
-- Respects `__len` metamethod (like Lua 5.2+).   Otherwise, always return
-- one less than the lowest integer index with a `nil` value in *x*, where
-- the `#` operator implementation might return the size of the array part
-- of a table.
-- @function len
-- @param x item to act on
-- @treturn int the length of *x*
-- @usage
--    x = {1, 2, 3, nil, 5}
--    --> 5 3
--    print(#x, len(x))
local function len(x)
   return (getmetamethod(x, '__len') or rawlen)(x)
end


-- Like Lua `pairs` iterator, but respect `__pairs` even in Lua 5.1.
-- @function pairs
-- @tparam table t table to act on
-- @treturn function iterator function
-- @treturn table *t*, the table being iterated over
-- @return the previous iteration key
-- @usage
--    for k, v in pairs {'a', b='c', foo=42} do process(k, v) end
local pairs = (function(f)
   if not f(setmetatable({},{__pairs=function() return false end})) then
      return f
   end

   return function(t)
      return(getmetamethod(t, '__pairs') or f)(t)
   end
end)(pairs)


-- What kind of variable declaration is this?
-- @treturn string 'C', 'Lua' or 'main'
local function what()
   local d = debug_getinfo(3, 'S')
   return d and d.what or 'C'
end


return setmetatable({
   --- Module table.
   -- @table strict
   -- @string version release version identifier


   --- Require variable declarations before use in scope *env*.
   --
   -- Normally the module @{strict:__call} metamethod is all you need,
   -- but you can use this method for more complex situations.
   -- @function strict
   -- @tparam table env lexical environment table
   -- @treturn table *env* proxy table with metamethods to enforce strict
   --    declarations
   -- @usage
   --   local _ENV = setmetatable({}, {__index = _G})
   --   if require 'std._debug'.strict then
   --      _ENV = require 'std.strict'.strict(_ENV)
   --   end
   --   -- ...and for Lua 5.1 compatibility, without triggering undeclared
   --   -- variable error:
   --   if rawget(_G, 'setfenv') ~= nil then
   --      setfenv(1, _ENV)
   --   end
   strict = function(env)
      -- The set of declared variables in this scope.
      local declared = {}

      --- Environment Metamethods
      -- @section environmentmetamethods

      return setmetatable({}, {
         --- Detect dereference of undeclared variable.
         -- @function env:__index
         -- @string n name of the variable being dereferenced
         __index = function(_, n)
            local v = env[n]
            if v ~= nil then
               declared[n] = true
            elseif not declared[n] and what() ~= 'C' then
               error("variable '" .. n .. "' is not declared", 2)
            end
            return v
         end,

         --- Proxy `len` calls.
         -- @function env:__len
         -- @tparam table t strict table
         __len = function() return len(env) end,

         --- Detect assignment to undeclared variable.
         -- @function env:__newindex
         -- @string n name of the variable being declared
         -- @param v initial value of the variable
         __newindex = function(_, n, v)
            local x = env[n]
            if x == nil and not declared[n] then
               local w = what()
               if w ~= 'main' and w ~= 'C' then
                  error("assignment to undeclared variable '" .. n .. "'", 2)
               end
            end
            declared[n] = true
            env[n] = v
         end,

         --- Proxy `pairs` calls.
         -- @function env:__pairs
         -- @tparam table t strict table
         __pairs = function()
            return pairs(env)
         end,
      })
   end,
}, {
   --- Module Metamethods
   -- @section modulemetamethods

   --- Enforce strict variable declarations in *env*.
   -- @function strict:__call
   -- @tparam table env lexical environment table
   -- @tparam[opt=1] int level stack level for `setfenv`, 1 means
   --    set caller's environment
   -- @treturn table *env* which must be assigned to `_ENV`
   -- @usage
   --   local _ENV = require 'std.strict'(_G)
   __call = function(self, env, level)
      env = self.strict(env)
      setfenv(1 + (level or 1), env)
      return env
   end,

   --- Lazy loading of strict submodules.
   -- Don't load everything on initial startup, wait until first attempt
   -- to access a submodule, and then load it on demand.
   -- @function __index
   -- @string name submodule name
   -- @treturn table|nil the submodule that was loaded to satisfy the missing
   --    `name`, otherwise `nil` if nothing was found
   -- @usage
   --   local strict = require 'std.strict'
   --   local version = strict.version
   __index = function(self, name)
      local ok, t = pcall(require, 'std.strict.' .. name)
      if ok then
         rawset(self, name, t)
         return t
      end
   end,
})
end
end

-- title:   game title
-- author:  game developer, email, etc.
-- desc:    short description
-- site:    website link
-- license: MIT License (change this to your license of choice)
-- version: 0.1
-- script:  lua

local _ENV = require 'std.strict' (_G)

local class = require 'middleclass'
local Character = class ('Character')
local Monster = class('Monster', Character)


empty = 0
dirt = {[32] = true,[33] = true,[34] = true}
rock = 22
sky = 35
t = 0

GAME = {
   playing = 1,
   game_over = 2,
   win = 3
}
gameState = GAME.playing

Direction = {
   left = {-1, 0},
   right = {1, 0},
   up = {0, -1},
   down = {0, 1}
}

-- ensure characters on on grid 
function on_grid(x,y)
   return x % 8 == 0 and y % 8 == 0
end

-- returns map tile id at pixel x,y 
function tile_at_pixel(x,y)
   return mget(math.floor(x/8), math.floor(y/8))
end

-- can monster walk? ensures monster is staying in tunnel 
function can_walk(x,y)
   return tile_at_pixel(x,y) == empty 
end

-- Manhattan distance so monster can chase the player 
function dist(ax, ay, bx, by)
   return math.abs(ax - bx) + math.abs(ay - by)
end


function Character:initialize(spr_id,x, y, movement_speed)
   self.spr_id = spr_id or 1
   self.x = x or 120
   self.y = y or 64
   self.movement_speed = movement_speed or 1
end

function Character:update()
end

function Character:draw()
   spr(self.spr_id, self.x, self.y,0)
end
function Character:borders(v)
   self.x = math.max(0, math.min(232, self.x))
   self.y = math.max(24, math.min(120, self.y ))
end

Player = class('Player', Character)

function Player:initialize(spr_id,x, y, movement_speed, lives, score)
   Character.initialize(self, spr_id, x, y, movement_speed)
   self.lives = lives or 5
   self.score = score or 0
   self.direction = 'down'
   self.harpoon = Harpoon:new(self)
   self.invulnerable_timer = 0
end

function Player:update(t)
   -- handle input and movement
   local dx, dy = 0, 0
   local temp = 0
   if t % 15 == 0 then temp = 16 else temp = 0 end
   if btnp(0,12, 6) then dy = -1 end
   if btnp(1, 12,6) then dy = 1 end
   if btnp(2, 12, 6) then dx = -1 end
   if btnp(3, 12, 6) then dx = 1 end

   if dx == -1 then self.direction = 'left' 
   elseif dx == 1 then self.direction = 'right' 
   elseif dy == -1 then self.direction = 'up' 
   elseif dy == 1 then self.direction = 'down' end

   if self.direction == 'left' then self.spr_id = 1 + temp
   elseif self.direction == 'right' then self.spr_id = 2+ temp
   elseif self.direction == 'up' then self.spr_id = 3 + temp
   elseif self.direction == 'down' then self.spr_id = 4+ temp end
   if btnp(4) then self.harpoon:fire(self.direction) end

   local new_x = self.x + dx * self.movement_speed
   local new_y = self.y + dy * self.movement_speed
   if get_tile_type(new_x, new_y) ~= 'rock' then
       self.x = new_x
       self.y = new_y
   end
   self.x = math.floor(self.x/8)*8
   self.y = math.floor(self.y/8)*8 
   self:borders()
end

function Player:dig(x,y)
   if get_tile_type(x,y) == 'dirt' then
      local tileX = math.floor(x/8)
      local tileY = math.floor(y/8)
      mset(tileX, tileY, empty)
      self.score = self.score + 10
      sfx(0)
   end
end

function Player:take_damage()
   if self.invulnerable_timer > 0 then return end --can't damage player if currently invulnerable
   self.lives = self.lives - 1
   self.invulnerable_timer = 60
   self.x, self.y = 120, 64 -- reset position to center

   if self.lives <= 0 then
      gameState = GAME.game_over --if no lives than game over
   end
end

Rock = class('Rock', Character)

function Rock:initialize(spr_id,x, y, movement_speed)
   Character.initialize(self, spr_id, x, y, movement_speed)
   self.fall_speed = movement_speed or 1
   self.falling = false
   self.fallen = false
end

function Rock:draw()
   spr(self.spr_id, self.x, self.y)
end

function Rock:update()
   -- if already fallen, do nothing
   if self.fallen then return end
   if get_tile_below(self.x, self.y) == 'empty' then
      self.y = self.y + self.fall_speed
      self.falling = true
      mset(math.floor(self.x/8), math.floor(self.y/8), empty)
   elseif get_tile_below(self.x, self.y) == 'dirt' and self.falling then
      self.fallen = true
      self.falling = false
      sfx(1)
   end
end

Harpoon = class('Harpoon')
function Harpoon:initialize(owner)
   self.owner = owner
   self.direction = 'up'
   self.active = false
   self.timer = 0
   self.directional_sprites = {
      up = 9,
      down = 10,
      left = 7,
      right = 8
   }
end

function Harpoon:update(monsters)
   -- if not active, do nothing
   if not self.active then return end
   local d = Direction[self.direction]
   local harpoon_x = self.owner.x + d[1] * 8
   local harpoon_y = self.owner.y + d[2] * 8

   for _, m in ipairs(monsters) do
      if boundingBoxCollision(harpoon_x, harpoon_y, 8, 8, m.x, m.y, 8, 8) then
         m.hp = m.hp - 1
         m.stunned_timer = 30
         if m.hp <= 0 then
            m.alive = false
            m.dead_timer = 30
            self.owner.score = self.owner.score + 300
         else
            self.owner.score = self.owner.score + 50
         end 
         self.active = false
         self.timer = 0
         return
      end
   end
   self.timer = self.timer - 1
   if self.timer <= 0 then
      self.active = false
   end
end

function Harpoon:draw()
   -- only draw if active and if not hitting dirt (harpoon should disappear if it hits dirt)
   if not self.active then return end
   local spr_id = self.directional_sprites[self.direction]
   local d = Direction[self.direction]
   local harpoon_x = self.owner.x + d[1] * 8
   local harpoon_y = self.owner.y + d[2] * 8

   if get_tile_type(harpoon_x, harpoon_y) == 'dirt' then
      self.active = false
      return
   end
   sfx(2)
   spr(spr_id, harpoon_x, harpoon_y)
end

function Harpoon:fire(direction)
   -- don't fire if already active
   if self.active then return end
   self.direction = direction or self.owner.direction
   self.active = true
   self.timer = 15
end

function Monster:initialize(spr_id,x, y)
   -- monsters have hp, can be stunned, and have a timer for how long they stay stunned or show dead sprite after dying
   Character.initialize(self, spr_id, x, y, 1)
   self.direction = 'left'
   self.alive = true

   self.hp = 1
   self.stunned_timer = 0
   self.dead_timer = 0
   self.stun_spr = spr_id
end

function Monster:pick_direction(player)
   local chosen_direction = self.direction
   local shortest_distance = nil --havent found distance yet 

   --check each possible direction 
   for direction_name, movement in pairs(Direction) do
      local new_x = self.x + movement[1] * 8
      local new_y = self.y + movement[2] * 8
      if can_walk(new_x, new_y) then
         local d = dist(new_x, new_y, player.x, player.y)
         if not shortest_distance or d < shortest_distance then
            shortest_distance = d
            chosen_direction = direction_name
         end
      end
   end
   return chosen_direction
end

function Monster:update(player)
   -- if monster is dead, decrement dead timer and do nothing else
   if not self.alive then 
      if self.dead_timer > 0 then self.dead_timer = self.dead_timer - 1 end
      return
   end

   if self.stunned_timer > 0 then 
      self.stunned_timer = self.stunned_timer - 1
      return
   end

   if on_grid(self.x, self.y) then
      self.direction = self:pick_direction(player)
   end

   local d = Direction[self.direction]
   local new_x = self.x + d[1] * self.movement_speed
   local new_y = self.y + d[2] * self.movement_speed 

   if can_walk(new_x, new_y) then 
      self.x, self.y = new_x, new_y
   end 
end

function Monster:draw()
   -- if monster is alive, draw normal sprite or stunned sprite if in stun timer
   if self.alive then
      if self.stunned_timer > 0 then
         spr(self.stun_spr, self.x, self.y)
      else
         spr(self.spr_id, self.x, self.y)
      end
   else
      spr(39, self.x, self.y)
   end
end

Dragon = class('Dragon', Monster)
function Dragon:initialize(x,y, speed)
   Monster.initialize(self, 5, x, y)
   self.movement_speed = speed or 0.5
   self.hp = 5
   self.stun_spr = 38
end 

Pooka = class('Pooka', Monster)
function Pooka:initialize(x,y, speed)
   Monster.initialize(self, 21, x, y)
   self.movement_speed = speed or 0.5
   self.hp = 3
   self.stun_spr = 37
end 

monsters = {
   Pooka:new(184,40, 0.5),
   Pooka:new(24,56, 0.5),
   Dragon:new(72,104, 0.5),
   Dragon:new(200,96, 0.5)
}

function get_tile_below(x,y)
   -- returns 'empty', 'rock', or 'dirt' based on tile below pixel x,y
   local t = tile(x,y+8)
   if empty == t then
      return 'empty'
   elseif rock == t then
      return 'rock'
   else
      return 'dirt'
   end
end

function draw_lives(lives)
   -- draw lives as hearts at bottom of screen
   local x0 = 4
   local y0 =  136-8
   local spacing = 10
   for i=1,lives do
      spr(6, x0 + (i-1) * spacing, y0, 0)
   end
end

function draw_score(score)
   -- draw score at bottom of screen
   print("Score: " .. score, 180, 129, 12)
end

function tile(x,y)
   -- returns tile id at pixel x,y
  local tileX = math.floor(x/8)
  local tileY = math.floor(y/8)
  return mget(tileX, tileY)
end

function get_tile_type(x,y)
   -- returns 'empty', 'dirt', 'rock', or 'unknown' based on tile at pixel x,y
   local t = tile(x,y)
   if empty == t then
      return 'empty'
   elseif dirt[t] then
      return 'dirt'
   elseif rock == t then
      return 'rock'
   else
      return 'unknown'
   end
end

rocks = {}
function spawn_rocks()
   -- scan map for rock tiles and spawn rock objects there
   rocks = {}
   for ty = 0, 15 do
      for tx = 0, 29 do
         if tile(tx*8, ty*8) == rock then
            table.insert(rocks, Rock:new(22, tx*8, ty*8, 0.5))
         end
      end
   end
end

function boundingBoxCollision(ax, ay, aw, ah, bx, by, bw, bh)
   -- check if bounding boxes overlap
   return ax < bx + bw and
          ax + aw > bx and
          ay < by + bh and
          ay + ah > by
end

taizo = Player:new(1, 120, 64, 8,5,0)
spawn_rocks()

function TIC()
   cls(0)
   if gameState == GAME.playing then 
      t = t + 1
      map(0,0,30,17,0,0)
      taizo:update(t)
      taizo:draw()
      taizo.harpoon:draw()
      taizo.harpoon:update(monsters)
      draw_lives(taizo.lives)
      draw_score(taizo.score)
      taizo:dig(taizo.x, taizo.y)
      
      local new_rocks = {}
      for _, rock in ipairs(rocks) do
         rock:update()

         if rock.falling then
            for _, m in ipairs(monsters) do
               if boundingBoxCollision(rock.x, rock.y, 8, 8, m.x, m.y, 8, 8) then
                  m.alive = false
                  m.dead_timer = 30
                  taizo.score = taizo.score + 1000
               end
            end
         end
         if not rock.fallen then
            rock:draw()
            table.insert(new_rocks, rock)
         end
      end
      rocks = new_rocks

      -- decrement invulnerability timer if active
      if taizo.invulnerable_timer > 0 then
         taizo.invulnerable_timer = taizo.invulnerable_timer - 1
      end

      local new_monsters = {}
      for _,m in ipairs(monsters) do
         if m.alive then
            m:update(taizo) -- monsters chase player
            m:draw()
            table.insert(new_monsters, m)
            if boundingBoxCollision(taizo.x, taizo.y, 8, 8, m.x, m.y, 8, 8) then
               taizo:take_damage()
            end
         else
            -- if monster is dead, show stunned sprite for a moment before removing
            m:update(taizo) -- update to decrement stun/dead timers
            m:draw() -- draw stunned sprite if still in stun timer
            if m.dead_timer > 0 then
               table.insert(new_monsters, m) -- keep in list until stun/dead timer fully expires
            end
         end
      end
      monsters = new_monsters
      if #monsters==0 then
         gameState = GAME.win
      end
   elseif gameState == GAME.game_over then
      cls(0)
      print("Game Over",95, 40, 12)
      print("Final Score: " .. taizo.score, 80, 60, 12)
      print("Press Z(B) to Restart", 70, 80, 12)

      if btnp(4) then
         reset()
      end
   elseif gameState == GAME.win then
      cls(0)
      print("You Win!",95, 40, 12)
      print("Final Score: " .. taizo.score, 70, 60, 12)
      print("Press Z(B) to Proceed to Continue", 35, 80, 12)

      if btnp(4) then
         gameState = GAME.playing
         taizo = Player:new(1, 120, 64, 8, taizo.lives, taizo.score)
         spawn_rocks()
         monsters = {
            Pooka:new(184,40,1),
            Pooka:new(24,56,1),
            Dragon:new(72,104,1),
            Dragon:new(200,96,1)
         }
         
      end
   end
end

-- <TILES>
-- 001:0cccccc0090909c0009999c0020cc99c222299a2020c99c0000cccc000cc0cc0
-- 002:0cccccc00c9090900c999900c99cc0202a9922220c99c0200cccc0000cc0cc00
-- 003:000200000022209cc002090cccc2c99c0c99c90ccc99999cccca9ccc0002c000
-- 004:000c2000ccc9acccc99999ccc09c99c0c99c2cccc090200cc902220000002000
-- 005:006666000666266006066666666060c060666000660066600066660066660666
-- 006:000000000ff0ff00fc2f22f0f22222f00f222f0000f2f000000f000000000000
-- 007:000000000000000000c000000c0c0000c000c0c200000c000000000000000000
-- 008:000000000000000000000c000000c0c02c0c000c00c000000000000000000000
-- 009:000c00000000c00000000c000000c000000c000000c00000000c000000020000
-- 010:000020000000c00000000c000000c000000c000000c00000000c00000000c000
-- 017:0cccccc0090909c0009999c0020cc99c222299a2020c99c0000cccc0000c00c0
-- 018:0cccccc00c9090900c999900c99cc0202a9922220c99c0200cccc0000c00c000
-- 019:000200000022209c0002090cccc2c99c0c99c90c0c99999cccca9ccc0002c000
-- 020:000c2000ccc9acccc99999c0c09c99c0c99c2cccc0902000c902220000002000
-- 021:0022220002333320234034022300300223333332023333200022220000400400
-- 022:00070770007d7d7007dddd7077ddddd77ddd7dd77dd7d7777d7dddd707077770
-- 032:444444444c444c44444c4444444444c444c44444444444c44c44c44444444444
-- 033:333333333333c3c33c33333333333c33333c33c3333333333c333c3333333333
-- 034:222222222222c22222c222c2222222222c222c222222222222c2c22222222222
-- 035:9999999999999999999999999999999999999999999999999999999999999999
-- 036:eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee
-- 037:0022220002333320233304322304004224004332234333320233322000222200
-- 038:0066660006111160611125166125225665225116615111160611116000666600
-- 039:0000000000eee0000eeeee000eecee000eccce000eecee000eecee000eeeee00
-- </TILES>

-- <MAP>
-- 001:323232323232323232323232323232323232323232323232323232323232000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- 002:323232323232323232323232323232323232323232323232323232323232000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- 003:020202020202020202020202020200000202020202020202020202020202000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- 004:020202020202020202020202020200000202020202020202020202020202000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- 005:020202000202610202020202020200000202020202000000000202020202000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- 006:020202000202020202020202020200000202020202020202020202020202000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- 007:121212001212121212121212121200001212121212121212121212121212000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- 008:121212001212121212121212120000000012121212121261121212121212000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- 009:121212001212121261121212121212121212121212121212121212121212000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- 010:121212121212121212121212121212121212121212121212121212121212000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- 011:222261222222222222222222222222222222222222222222222222222222000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- 012:222222222222222222222222222222222222222222222222220022222222000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- 013:222222222222220000000022222222222261222222222222220022222222000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- 014:222222222222222222222222222222222222222222222222220022222222000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- 015:222222222222222222222222222222222222222222222222222222222222000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- </MAP>

-- <WAVES>
-- 000:0000000fffffffff00000000ffffffff
-- 001:0123456789abcdeffedcba9876543210
-- 002:0123456789abcdef0123456789abcdef
-- 004:75556442100000000400000030000000
-- </WAVES>

-- <SFX>
-- 000:b700a700970097009700a700b700b700b700b700a70097009700a700a700a700b700c700c700d70fe70ee70ee70de70de70cf70cf70bf70bf70af708500000000000
-- 001:1300230043004300530073009300c300e300f300f300f300f300f300f300f300f300f300f300f300f300f300f300f300f300f300f300f300f300f300100000000000
-- 002:c00fd070c000b0a0b000a070a000a050b000b020a000b000d000e000f000f000f000f002f003f004f005f005f005f005f005f00df00cf00bf00af00030b000000000
-- </SFX>

-- <TRACKS>
-- 000:100000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- </TRACKS>

-- <PALETTE>
-- 000:1a1c2ca1ba99b13e53ef7d57ffcd75a7f07038b76461280029366f3b5dc941a6f673eff7f4f4f4964500566c86333c57
-- </PALETTE>

