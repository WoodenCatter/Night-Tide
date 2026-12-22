extends "res://demo/item_art.gd"

# A single logical canvas keeps the header, columns and footer registered at any scale.
const PANEL:=Vector2(1184,692)
const CLOSE:=Rect2(1038,22,122,44)
const RAIL:=Rect2(24,88,268,488)
const CONTENT:=Rect2(308,88,852,488)
const SOFT:="a7c6cd"
const LINE:="315567"
const CARD:="123346"
const ROW:="1a3d50"
const ACCENT:="6be5ca"
const SECONDARY:="285064"
var g
var page_title:=""
var english:=""

func configure(game):
	g=game
	face=g.font
	size=PANEL
	get_viewport().size_changed.connect(fit)
	fit()

func fit():
	var vp:=get_viewport().get_visible_rect().size
	scale=Vector2.ONE*minf(1.,minf((vp.x-40.)/PANEL.x,(vp.y-40.)/PANEL.y))
	position=((vp-PANEL*scale)*.5).round()

static func colors(kind:String,hover:bool,pressed:=false)->Array:
	match kind:
		"hot":return [("49bfae" if pressed else ("a0f7e5" if hover else ACCENT)),DEEP]
		"danger":return [("ff8976" if pressed else ("80434a" if hover else "533741")),DEEP if pressed else "ffc0ac"]
		"selected":return ["ffdc93" if hover else GOLD,DEEP]
	return [("397488" if pressed else ("326579" if hover else SECONDARY)),WHITE]

func frame(caption:String,slug:String):
	plate(Rect2(Vector2.ZERO,PANEL),"091f2efc","466675")
	rect(24,28,5,32,ACCENT)
	title(44,54,caption,27)
	var offset:=44.+face.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,27).x+16.
	title(offset,53,slug,15,ACCENT)
	title(609,51,"%d CR"%g.s.money,19,GOLD,188,HORIZONTAL_ALIGNMENT_RIGHT)
	stroke(819,32,819,56,LINE,1)
	title(842,51,"渔获   %d / %d"%[g.s.bag.size(),g.s.capacity],17)
	stroke(24,596,1160,596,LINE,1.)

func _draw():
	if not g:return
	frame(page_title,english)
	plate(CONTENT,CARD)
	stroke(332,164,1136,164,LINE,1.)
	# Console footer. Same left and right margins as the two panels above.
	title(24,650,"DAY  %02d"%g.day(),17,MINT)
	stroke(114,631,114,655,LINE,1.)
	title(136,650,g.time_text(),17)

