^r3/lib/sdl2gfx.r3
^r3/util/txfont.r3
^r3/lib/rand.r3
^r3/lib/sdl2mixer.r3

#font

##aurate 44100 |48000 
#audevice 
#auspec * 32

::sminit | -- ..
	aurate $8010 2 1024 Mix_OpenAudio | minimal buffer for low latency

	aurate	'auspec 0 + d! |freq
	$8010	'auspec 4 + w! |format: 16-bit signed
	2		'auspec 6 + c! |channels: stereo
	2048	'auspec 8 + w! |samples: 2048 frame buffer
	0		'auspec 16 + ! |callback: null (push mode)

	0 0 'auspec 0 0 SDL_OpenAudioDevice 'audevice !
	audevice 0 SDL_PauseAudioDevice
	;	
	
#outbuffer * 8192 | Final output buffer (16-bit samples)

#tr
#t

:calc1
	3 t * t 5 / or ;
	
:calc9.1
	t 63 / t 4 * and t t * >> t 7 / or ;

:genAudio | genera audio
	ab[
	'outbuffer >b
	2048 ( 1? 1-
		tr 5 / 't !
		|$ffff randmax 
		|calc1
		calc9.1
		8 <<
		
		| to stereo
		dup 16 << or 
		db!+
		
		1 'tr +!
		) drop 
	]ba		
	;	

:grafico
$ffffff color
	'outbuffer >a
	0 ( 1024 <?
		dup
		da@+
		8 >> $ff and
		300 swap - 
		point
		1+ ) drop
	;
	
#smqueue 8192 

:smupdate
	audevice SDL_GetQueuedAudioSize smqueue >=? ( drop ; ) drop
	genAudio
	audevice 'outbuffer 8192 SDL_QueueAudio
	;
	

:main
	0 cls
	smupdate
	grafico
	SDLredraw
	sdlkey
	>esc< =? ( exit )
	drop
	;

:
	"ByteBeat" 1024 600 SDLinit
	"media/ttf/Roboto-bold.ttf" 16 txload 'font !
	
	sminit
	'main SDLshow
	
;