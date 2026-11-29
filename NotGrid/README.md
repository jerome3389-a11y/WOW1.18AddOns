
# NotGrid
NotGrid是一款适用于《魔兽世界》经典怀旧服（1.12.1版本）和乌龟服的团队和小队框架插件。它在很大程度上基于原始插件Grid开发，但减少了一些Grid的功能，又添加了新的功能。它支持Clique的按键绑定和宏、Lazyspell、healcomm、在单位框架周围显示八个增益/减益图标、低法力值和仇恨警告、近战距离检测、宠物以及一个简单的配置菜单，用于调整大小和颜色等通用选项。

## 使用方法
输入/notgrid或/ng来显示配置菜单。
输入/notgrid reset来恢复默认设置。
使用/来分隔一个图标上需要追踪的多个增益/减益效果。
在宏中使用 /ngcast 法术名(等级 X) 来进行鼠标指向施法。

## 可选依赖项
Clique：允许你通过点击单位框架进行点击施法。
LazySpell：启用Clique和/ngcast自动根据单位生命值缺失调整施法等级。

## 额外说明
如果你遇到框架边框/边缘大小不均匀或被生命条裁剪的问题，请确保设置了正确的UI缩放。
简而言之：如果你使用的是1920x1080分辨率，正确的UI缩放值是768/1080 = 0.7111...，你可以通过在聊天框中输入/console UIScale 0.7111111111来设置。


# NotGrid
NotGrid is a party and raid frame addon for Vanilla World of Warcraft (1.12.1). While heavily based off of the original addon Grid, it both lacks some Grid features as well as adds new ones. It supports Clique keybinds & macros, Lazyspell, healcomm, eight buff/debuff icons around the unit frame, low mana & aggro warning, proximity checking, pets, and a simple config menu for general resizing/coloring options.


## Usage
Use */notgrid* or */ng* to show the config menu.  
Use */notgrid grid* to generate a style similar to the original grid.  
Use */notgrid reset* to restore the default settings.  
Use / for separating multiple Buffs/Debuffs to track on one icon.  
Use */ngcast spellname(Rank X)* in macros for mouseover casting.

## Optional Dependencies
Clique: Enables click-casting on your unit frames.  
LazySpell: Enables Clique and /ngcast auto spell rank scaling depending on unit health deficit.

## Additional Note
If you're having issues with the frame borders/edges being un-uniformly sized or appearing clipped by the healthbar make sure to have a proper [UI scale](http://wow.gamepedia.com/UI_Scale) set.  
TLDR: If you play with a 1920x1080 resolution, the correct UI scale would be 768/1080 = 0.7111..., and you would set that by typing */console UIScale 0.7111111111* in the chat.
