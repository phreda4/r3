| r3 trace runtime, included by the code made for r3trace.r3
| PHREDA 2026
| same words as inc-prof.r3, so r3genprof.r3 makes the calls
| the stack of words is in shared memory: it stays after a crash
| 0 state (0 not started, 1 running, 2 finished) | 8 depth | 16 ring of 1024 rows
^r3/lib/memshare.r3

##trshare 0 0 8208 "/r3trace"
#trm

::profile_mem | cnt --
	drop 'trshare inisharev
	trshare 'trm ! 1 trm ! ;

::profile_start | n --
	trm 0? ( 2drop ; )
	8 + @ dup $3ff and 3 << trm 16 + +	| n depth adr
	rot swap ! 1+ trm 8 + ! ;

::profile_end | n --
	drop trm 0? ( drop ; )
	-1 swap 8 + +! ;

::profile_save | --
	trm 0? ( drop ; ) 2 swap ! ;
