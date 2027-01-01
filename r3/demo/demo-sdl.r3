| RIMM demo over SDL2:   ./r3lin r3/lib/gui/demo-sdl.r3

^r3/lib/gui/rimmsdl.r3
^./demo-rimm.r3

:main
	$101010 cls
	demoFrame
	SDLredraw
	sdlkey
	>esc< =? ( exit )
	demoKey ;

:
	"RIMM demo SDL" 1024 700 SDLinitR
	| after loading several fonts select one with txfont 
	"media/ttf/RobotoMono.ttf" 14 txload
	"media/ttf/Roboto-Medium.ttf" 18 txload dup txfont
	demoFonts!
	"SDL2" demoBack!
	'main SDLshow
	SDLquit ;
