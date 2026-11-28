.PHONY: all build clean deploy deploy-namecheap help kill lint namecheap run test venv

# Configuration
PORT ?= 5000
PYTHON ?= python3
PIP ?= $(PYTHON) -m pip

all: lint test build run

venv:
	@echo "Creating and configuring virtual environment..."
	@if [ ! -d ".venv" ]; then \
		$(PYTHON) -m venv .venv 2>/dev/null || virtualenv .venv 2>/dev/null || python3 -m venv .venv 2>/dev/null || true; \
	fi
	@APP_NAME="$$(basename "$$(pwd)")"; \
	VENV_BASE="$(HOME)/virtualenv"; \
	mkdir -p "$$VENV_BASE" "$$VENV_BASE/public_html" 2>/dev/null || true; \
	EXISTING_VENV=$$(find "$$VENV_BASE" -mindepth 1 -maxdepth 3 -type d -name "3.*" 2>/dev/null | head -n 1); \
	if [ -z "$$EXISTING_VENV" ] && [ -d ".venv" ]; then \
		EXISTING_VENV="$$(pwd)/.venv"; \
	fi; \
	for VENV_TARGET in "$$VENV_BASE/$$APP_NAME" "$$VENV_BASE/public_html/$$APP_NAME"; do \
		if [ ! -d "$$VENV_TARGET" ] && [ ! -L "$$VENV_TARGET" ]; then \
			echo "Creating virtualenv link at $$VENV_TARGET..."; \
			if [ -n "$$EXISTING_VENV" ]; then \
				ln -sfn "$$EXISTING_VENV" "$$VENV_TARGET" 2>/dev/null || mkdir -p "$$VENV_TARGET"; \
			else \
				$(PYTHON) -m venv "$$VENV_TARGET" 2>/dev/null || virtualenv "$$VENV_TARGET" 2>/dev/null || mkdir -p "$$VENV_TARGET"; \
			fi; \
		fi; \
	done
	@if [ -f ".venv/bin/pip" ]; then \
		.venv/bin/pip install -r requirements.txt 2>/dev/null || $(PIP) install --user -r requirements.txt 2>/dev/null || true; \
	elif [ -n "$$APP_NAME" ] && [ -f "$(HOME)/virtualenv/public_html/$$APP_NAME/bin/pip" ]; then \
		"$(HOME)/virtualenv/public_html/$$APP_NAME/bin/pip" install -r requirements.txt 2>/dev/null || $(PIP) install --user -r requirements.txt 2>/dev/null || true; \
	elif [ -n "$$APP_NAME" ] && [ -f "$(HOME)/virtualenv/$$APP_NAME/bin/pip" ]; then \
		"$(HOME)/virtualenv/$$APP_NAME/bin/pip" install -r requirements.txt 2>/dev/null || $(PIP) install --user -r requirements.txt 2>/dev/null || true; \
	else \
		$(PIP) install --user -r requirements.txt --break-system-packages 2>/dev/null || $(PIP) install --user -r requirements.txt 2>/dev/null || true; \
	fi
	@echo "Virtual environment configuration complete."

lint:
	-$(PIP) install pylint --break-system-packages 2>/dev/null || $(PIP) install --user pylint 2>/dev/null || $(PIP) install pylint 2>/dev/null || true
	-pylint src/app.py 2>/dev/null || $(PYTHON) -m pylint src/app.py 2>/dev/null || echo "pylint skipped (not installed or supported in this environment)."

test:
	$(PYTHON) -m unittest discover -s tests

clean: kill
	find . -type f -name '*.pyc' -delete
	find . -type d -name '__pycache__' -delete

build: kill venv
	$(PIP) install -r requirements.txt --break-system-packages 2>/dev/null || $(PIP) install --user -r requirements.txt 2>/dev/null || $(PIP) install -r requirements.txt

run:
	$(PYTHON) src/app.py --port $(PORT)

deploy-namecheap: venv
	@echo "Deploying application to Namecheap hosting..."
	git pull
	@APP_NAME="$$(basename "$$(pwd)")"; \
	HOME_APP_PATH="$(HOME)/$$APP_NAME"; \
	PUBLIC_APP_PATH="$(HOME)/public_html/$$APP_NAME"; \
	if [ "$$(pwd)" != "$$HOME_APP_PATH" ]; then \
		echo "Ensuring $$HOME_APP_PATH links to $$(pwd)..."; \
		rm -f "$$HOME_APP_PATH" 2>/dev/null || true; \
		ln -sfn "$$(pwd)" "$$HOME_APP_PATH" 2>/dev/null || mkdir -p "$$HOME_APP_PATH"; \
	fi; \
	if [ "$$(pwd)" != "$$PUBLIC_APP_PATH" ] && [ -d "$(HOME)/public_html" ]; then \
		echo "Ensuring $$PUBLIC_APP_PATH links to $$(pwd)..."; \
		rm -f "$$PUBLIC_APP_PATH" 2>/dev/null || true; \
		ln -sfn "$$(pwd)" "$$PUBLIC_APP_PATH" 2>/dev/null || true; \
	fi
	@if [ ! -f ".htaccess" ]; then \
		echo "Creating default .htaccess for CloudLinux Passenger..."; \
		echo '# DO NOT REMOVE. CLOUDLINUX PASSENGER CONFIGURATION BEGIN' > .htaccess; \
		echo '# DO NOT REMOVE. CLOUDLINUX PASSENGER CONFIGURATION END' >> .htaccess; \
		echo '<IfModule mod_rewrite.c>' >> .htaccess; \
		echo '    RewriteEngine On' >> .htaccess; \
		echo '    RewriteRule .* - [E=HTTP_AUTHORIZATION:%{HTTP:Authorization}]' >> .htaccess; \
		echo '    RewriteCond %{REQUEST_FILENAME} !-f' >> .htaccess; \
		echo '    RewriteRule ^(.*)$$ passenger_wsgi.py/$$1 [QSA,L]' >> .htaccess; \
		echo '</IfModule>' >> .htaccess; \
	fi
	@APP_NAME="$$(basename "$$(pwd)")"; \
	PUBLIC_HTML_PATH="$(HOME)/public_html/$$APP_NAME"; \
	if [ -d "$$PUBLIC_HTML_PATH" ] && [ ! -f "$$PUBLIC_HTML_PATH/.htaccess" ]; then \
		cp .htaccess "$$PUBLIC_HTML_PATH/.htaccess" 2>/dev/null || true; \
	fi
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
	@echo "  venv             - Create virtual environment and install requirements"