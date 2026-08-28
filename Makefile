CC = nvc 
FLAGS = --std=2008
all:
	$(CC) -a --relaxed --dump-sv=main.sv main.vhd
	$(CC) -a --relaxed --dump-sv=tb.sv tb.vhd
	$(CC) -e tb
	$(CC) -r tb --wave=waveform.ghw --stop-time=20ns
build:
	
	
