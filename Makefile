.PHONY: all build clean deploy deploy-namecheap help kill lint namecheap run test

# Configuration
PORT ?= 5000
PYTHON ?= python3
PIP ?= $(PYTHON) -m pip

all: lint test build run

lint:
	-$(PIP) install pylint --break-system-packages 2>/dev/null || $(PIP) install --user pylint 2>/dev/null || $(PIP) install pylint 2>/dev/null || true
	-pylint src/app.py 2>/dev/null || $(PYTHON) -m pylint src/app.py 2>/dev/null || echo "pylint skipped (not installed or supported in this environment)."

test:
	$(PYTHON) -m unittest discover -s tests

clean: kill
	find . -type f -name '*.pyc' -delete
	find . -type d -name '__pycache__' -delete

build: kill
	$(PIP) install -r requirements.txt --break-system-packages 2>/dev/null || $(PIP) install --user -r requirements.txt 2>/dev/null || $(PIP) install -r requirements.txt

run:
	$(PYTHON) src/app.py --port $(PORT)

deploy-namecheap:
	@echo "Deploying application to Namecheap hosting..."
	git pull
	$(PIP) install -r requirements.txt --break-system-packages 2>/dev/null || $(PIP) install --user -r requirements.txt 2>/dev/null || $(PIP) install -r requirements.txt
	mkdir -p tmp
	touch tmp/restart.txt
	-touch passenger_wsgi.py
	@echo "Deployment to Namecheap completed successfully."

namecheap: deploy-namecheap

deploy: deploy-namecheap

kill:
	@echo "Killing any running Flask application instances..."
	-pkill -f "python src/app.py" 2>/dev/null || true
	-pkill -f "python.*app.py" 2>/dev/null || true
	-pkill -f "flask" 2>/dev/null || true
	-pkill -f "python.*5000" 2>/dev/null || true
	-pkill -f "python.*8009" 2>/dev/null || true
	-pkill -f "python.*8080" 2>/dev/null || true
	@echo "Done."

help:
	@echo "Available targets:"
	@echo ""
	@echo "Configuration:"
	@echo "  PORT   - Port number for the application (default: 5000)"
	@echo "           Usage: make run PORT=8080"
	@echo "  PYTHON - Python binary to use (default: python3)"
	@echo "  all              - Run lint, test, build, and run in sequence"
	@echo "  build            - Kill running instances and install dependencies"
	@echo "  clean            - Kill running instances and remove .pyc files"
	@echo "  deploy-namecheap - Deploy application to Namecheap hosting via terminal (aliases: namecheap, deploy)"
	@echo "  help             - Show this help message"
	@echo "  kill             - Kill any running Flask application instances"
	@echo "  lint             - Install and run pylint on src/app.py (skipped if unavailable)"
	@echo "  run              - Run the application on port $(PORT)"
	@echo "  test             - Run unit tests"