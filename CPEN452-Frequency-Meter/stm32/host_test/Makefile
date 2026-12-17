CC=gcc
CFLAGS=-O2 -Wall -Wextra -std=c11
test: test_core
	./test_core vec_text.txt
test_core: test_core.c ../fm_core.c ../fm_core.h
	$(CC) $(CFLAGS) -o $@ test_core.c ../fm_core.c -lm
clean:
	rm -f test_core
