| ffmpeg.dll / libffmpeg.so / libffmpeg.dylib
| PHREDA 2024

^r3/lib/core.r3
^r3/lib/math.r3

#sys-IniVideo
#sys-LoadVideo
#sys-VideoBox
#sys-VideoPoly
#sys-VideoFlag
#sys-VideoTex
#sys-PlayVideo
#sys-StopVideo
#sys-PauseVideo
#sys-SeekVideo
#sys-SeekVideoFrame
#sys-SpeedVideo
#sys-VideoPos
#sys-ShutdownVideo

::IniVideo sys-IniVideo sys1 drop ;
::LoadVideo sys-LoadVideo sys2 ;
::VideoBox sys-VideoBox sys2 drop ;
::VideoPoly sys-VideoPoly sys5 drop ;
::VideoFlag sys-VideoFlag sys1 ;
::VideoTex sys-VideoTex sys1 ;
::PlayVideo sys-PlayVideo sys1 drop ;
::StopVideo sys-StopVideo sys1 drop ;

| PlayVideo ALTERNA pausa/play. Para estado explicito usar PauseVideo.
::PauseVideo | video on --       1=pausa 0=play
	sys-PauseVideo sys2 drop ;

| tiempo en punto fijo 48.16 (1.0 = 1 segundo = $10000), igual que el resto de r3
::SeekVideo | video t --         ir a t y seguir reproduciendo
	sys-SeekVideo sys2 drop ;

::SeekVideoFrame | video n --    ir al frame n (0 = primero)
	sys-SeekVideoFrame sys2 drop ;

::SpeedVideo | video pct --      100=x1 (con audio) 50=x0.5 200=x2 (sin audio) 10..400
	sys-SpeedVideo sys2 drop ;

::VideoPos | video -- t          posicion actual 48.16 (la nativa se llama VideoTime)
	sys-VideoPos sys1 ;

| detiene todos los videos y espera sus hilos: llamar antes de destruir el renderer / salir
::ShutdownVideo | --
	sys-ShutdownVideo sys0 drop ;

##LOADING		$20
##VID_NO_AUDIO  $10
##VID_LOOP		$8
##VID_WAIT		$4
##VID_KEEP		$40 | al terminar queda en el ultimo frame esperando un seek
##VID_ENDED	$80 | (solo lectura en VideoFlag) llego al final con VID_KEEP
##VID_LIVE	$100 | camara / stream en vivo (rtsp:// rtmp:// http:// mjpeg, hls): baja latencia,
			 | reconexion automatica (VideoFlag informa LOADING), sin seek ni velocidad

::VideoTime | video -- len
	videoFlag 32 >> 0 max ;
	
::VideoSize | video -- w h
	videoFlag 8 >> dup 12 >> $fff and swap $fff and ;

::VideoEnded | video -- 0/$80
	videoFlag $80 and ;

::SeekVideoSec | video sec --
	16 << SeekVideo ;

::SeekVideoMs | video ms --
	16 << 1000 / SeekVideo ;

::VideoPosMs | video -- ms
	VideoPos 1000 16 *>> ;

|----------------------	
#vert [ 0 0 0 0 0
		0 0 0 0 0
		0 0 0 0 0
		0 0 0 0 0 
	]

#index [ 0 1 2 2 3 0 ]	

#ym #xm
#dx #dy
	
|-------------------	
:fillfull
	'vert >a 
	-1 0 $3f800000 |1.0 f2fp 
	8 a+ pick2 da!+ over da!+ over da!+
	8 a+ pick2 da!+ dup da!+ over da!+
	8 a+ pick2 da!+ dup da!+ dup da!+
	8 a+ pick2 da!+ over da!+ dup da!
	3drop ;

:fillvertxy | x y --
	'vert >a
	over xm - i2fp da!+ dup ym - i2fp da!+ 12 a+ 
	over xm + i2fp da!+ dup ym - i2fp da!+ 12 a+
	over xm + i2fp da!+ dup ym + i2fp da!+ 12 a+
	swap xm - i2fp da!+ ym + i2fp da!+
	;

:rotxya! | x y x1 y1 -- x y
	over dx * over dy * - | x y x1 y1 x'
	17 >> pick4 + i2fp da!+
	swap dy * swap dx * + | x y y'
	17 >> over + i2fp da!+ 
	;	

:fillvertr | x y ang --
	sincos 'dx ! 'dy !
	'vert >a
	xm neg ym neg rotxya! 12 a+
	xm ym neg rotxya! 12 a+
	xm ym rotxya! 12 a+
	xm neg ym rotxya!
	2drop ;

|-------------------------	
::vshow | x y img --
	dup >r VideoSize 2/ 'ym ! 2/ 'xm ! 
	ab[ fillfull fillvertxy ]ba 
	r> 'vert 4 'index 6 VideoPoly ;
	
::vshowZ | x y zoom img --
	dup >r VideoSize 
	pick2 17 *>> 'ym ! 17 *>> 'xm !
	ab[ fillfull fillvertxy ]ba 
	r> 'vert 4 'index 6 VideoPoly ;

::vshowR | x y ang img --
	dup >r VideoSize 'ym ! 'xm !
	ab[ fillfull fillvertr ]ba 
	r> 'vert 4 'index 6 VideoPoly ;

::vshowRZ | x y ang zoom img --
	dup >r VideoSize | x y a z w h
	pick2 16 *>> 'ym ! 16 *>> 'xm ! 
	ab[ fillfull fillvertr ]ba 
	r> 'vert 4 'index 6 VideoPoly ;
	
|----- BOOT	
:
|WIN|	".\\dll" SetDllDirectory
|WIN|	"ffmpeg.dll" loadlib
|LIN|	"dll/libffmpeg.so" loadlib
|MAC|	"dll/libffmpeg.dylib" loadlib
	dup "IniVideo" getproc 'sys-IniVideo !	
	dup "LoadVideo" getproc 'sys-LoadVideo !
	dup "VideoBox" getproc 'sys-VideoBox !
	dup "VideoPoly" getproc 'sys-VideoPoly !	
	dup "VideoFlag" getproc 'sys-VideoFlag ! 
	dup "VideoTex" getproc 'sys-VideoTex ! 
	dup "PlayVideo" getproc 'sys-PlayVideo !	
	dup "StopVideo" getproc 'sys-StopVideo !
	dup "PauseVideo" getproc 'sys-PauseVideo !
	dup "SeekVideo" getproc 'sys-SeekVideo !
	dup "SeekVideoFrame" getproc 'sys-SeekVideoFrame !
	dup "SpeedVideo" getproc 'sys-SpeedVideo !
	dup "VideoTime" getproc 'sys-VideoPos !
	dup "ShutdownVideo" getproc 'sys-ShutdownVideo !
	drop
|WIN|	"" SetDllDirectory
	;

