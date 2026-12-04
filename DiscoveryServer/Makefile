PYTHON ?= python3
HOST ?= 0.0.0.0
PORT ?= 8731
SERVER := .build/server.pyc

.PHONY: build run check clean
.DELETE_ON_ERROR:

build: $(SERVER)

$(SERVER): server.py Makefile
	@mkdir -p .build
	$(PYTHON) -c 'import py_compile; py_compile.compile("server.py", cfile="$(SERVER)", doraise=True)'

run: build
	$(PYTHON) "$(SERVER)" --host "$(HOST)" --port "$(PORT)"

check: build
	$(PYTHON) "$(SERVER)" --help

clean:
	rm -rf .build
