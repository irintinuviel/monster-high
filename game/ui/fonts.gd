class_name Fonts
## Zestaw fontów gry - każdy napis bierze krój według swojej roli, nie jeden wspólny.
## Fonty z paczki Monster High tam, gdzie da się je mieć, reszta to darmowe odpowiedniki.
## Licencje: art/ui/fonts/licenses/README.txt (część jest tylko do użytku niekomercyjnego!).
##
##   DISPLAY  Green Fuz          wielkie horrorowe tytuły (plansza rozdziału) - z paczki
##   CREEPY   Creepster          ramka HUD (CHAPTER / DAYTIME), piętro na mapie
##   NAME     MH Alphabet        imiona postaci, logo - font z alfabetu Monster High (tools/make_mhfont.py)
##   FANCY    Frakturika         nagłówek Report Card - z paczki („2 cool comic”)
##   HEADER   Bebas Neue         nagłówki i etykiety (iCoffin, nazwa pokoju, panel mapy) - jak „Marigny Black”
##   BOLD     Nunito Black       przyciski, listy, krótkie napisy UI - jak „Helvetica Rounded Black”
##   BODY     Nunito SemiBold    tekst dialogów i opisów
##   MARKER   Permanent Marker   komunikaty, pytania, okrzyki - jak „Brush Up”
##   HAND     Gochi Hand         notatki, podpowiedzi - jak „Giggles” / „GFY Kimberly”
##   TYPE     Special Elite      akta: dowody, regulamin, dane w kartach - jak „Courier” / „Tectura”
##   GOTHIC   Gothikka           tabliczki na drzwiach, mównice, mapa, tytuł na planszy postaci - z paczki
##   STAMP    Fight Night        wielkie hasła na rozprawie (NONSTOP DEBATE) - z paczki
##   FASHION  Abril Fatface      eleganckie podtytuły - jak „Haunt Couture” / „Ohno Blazeface”
##   VARSITY  Graduate           legitymacje, etykiety na mapie

const DISPLAY := preload("res://art/ui/fonts/GreenFuz.otf")
const CREEPY := preload("res://art/ui/fonts/Creepster-Regular.ttf")
const FANCY := preload("res://art/ui/fonts/Frakturika.ttf")
const NAME := preload("res://game/ui/fonts/name.tres")
const HEADER := preload("res://game/ui/fonts/header.tres")
const BOLD := preload("res://game/ui/fonts/bold.tres")
const BODY := preload("res://game/ui/dialog/font_text.tres")
const MARKER := preload("res://art/ui/fonts/PermanentMarker-Regular.ttf")
const HAND := preload("res://art/ui/fonts/GochiHand-Regular.ttf")
const TYPE := preload("res://art/ui/fonts/SpecialElite-Regular.ttf")
const GOTHIC := preload("res://art/ui/fonts/Gothikka.ttf")
const STAMP := preload("res://art/ui/fonts/FightNight.otf")
const FASHION := preload("res://art/ui/fonts/AbrilFatface-Regular.ttf")
const VARSITY := preload("res://art/ui/fonts/Graduate-Regular.ttf")
