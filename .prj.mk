## Project tooling makefile
##
## Проектные переопределения команд Makefile.
## Команды, не используемые проектом, оставлены пустыми.

## Основной исполняемый файл проекта.
BIN01 := $(DIR)/bin/$(APP)
## Файл с идентификатором процесса запущенного приложения.
PIDF01 := $(DIR)/run/$(APP).pid
PIDN01 = $(shell if [ -f "$(PIDF01)" ]; then cat "$(PIDF01)"; fi)

## Встраивание статических ресурсов в приложение.
embed:
.PHONY: embed

## Компиляция проекта.
build:
	@mkdir -p "$(DIR)/bin"; true
	@MAINPACKAGES=`go list -f '{{if eq .Name "main"}}{{.ImportPath}} {{end}}' ./... 2>/dev/null`; \
	if [ -n "$${MAINPACKAGES}" ]; then \
		for PKG in $${MAINPACKAGES}; do \
			NAME=`basename "$${PKG}"`; \
			go build -o "$(DIR)/bin/$${NAME}" "$${PKG}" || exit 1; \
		done; \
	else \
		go build ./...; \
	fi
.PHONY: build

## Запуск приложения в режиме разработки.
dev:
.PHONY: dev

## Запуск приложения в продакшн режиме.
run:
.PHONY: run

## Принудительное завершение процесса запущенного приложения.
kill:
	@if [ ! "$(PIDN01)x" = "x" ]; then \
		sudo kill -KILL "$(PIDN01)" 2>/dev/null; \
		if [ $$? -ne 0 ]; then \
			echo "Нет такого процесса: $(PIDN01)"; \
		else \
			rm "$(PIDF01)" 2>/dev/null; true; \
		fi; \
	else \
		echo "Файл '$(PIDF01)' отсутствует или пуст."; \
	fi
.PHONY: kill

## Вывод на экран версии приложения.
version: v
.PHONY: version
v:
	@"$(BIN01)" version 2>/dev/null; true
.PHONY: v

## Сборка RPM пакета.
## Имя пакета определяется по spec-файлу, расположенному в директории misc/.
RPM_OS ?= leap
RPM_SPEC = $(shell ls "$(DIR)/misc"/*.spec 2>/dev/null | head -1)
RPM_APP  = $(shell basename "$(RPM_SPEC)" .spec 2>/dev/null)
RPMBIN := $(DIR)/bin/$(RPM_APP)
RPMVERSION = $(shell "$(RPMBIN)" version 2>/dev/null; true)
RPMVERN = $(shell echo "$(RPMVERSION)" | awk -F '-' '{ print $$1 }')
RPMVERB = $(shell echo "$(RPMVERSION)" | awk -F 'build.' '{ print $$2 }')
RPMVERN = 2.0.0
RPMVERB = "build.$(DATE)"

ifeq ($(strip $(RPM_APP)),)
rpm:
	@echo "Сборка RPM пакета не настроена: поместите spec файл в директорию misc/."
else
rpm:
	@## Подготовка папок для утилиты создания RPM пакета.
	@mkdir -p "$(DIR)/rpmbuild/"{BUILD,BUILDROOT,RPMS,SOURCES,SPECS,SRPMS}; true
	@## Копирование файлов, описанных в переменной PROJECT_RPM_BUILD_SOURCE файла .prj.mk.
	@for item in $(PROJECT_RPM_BUILD_SOURCE); do \
		SRC=`echo "$${item}" | awk -F':' '{ print $$1 }'`; \
		DST=`echo "$${item}" | awk -F':' '{ print $$2 }'`; \
		cp -v "$(DIR)/$${SRC}" "$(DIR)/rpmbuild/$${DST}" || true; \
	done
	@## Копирование spec файла и бинарного файла приложения.
	@if [ -f "$(RPM_SPEC)" ]; then cp -v "$(RPM_SPEC)" "$(DIR)/rpmbuild/SPECS/$(RPM_APP).spec"; fi
	@if [ -f "$(RPMBIN)" ]; then cp -v "$(RPMBIN)" "$(DIR)/rpmbuild/SOURCES/$(RPM_APP)"; fi
	@## Выполнение проектных команд подготовки данных.
	$(call PROJECT_RPM_BUILD)
	@## Обновление секции changelog из git log.
	@if command -v changelogmaker >/dev/null 2>&1; then \
		mv "$(DIR)/rpmbuild/SPECS/$(RPM_APP).spec" "$(DIR)/rpmbuild/SPECS/src.spec"; \
		cd "$(DIR)" && changelogmaker -s "$(DIR)/rpmbuild/SPECS/src.spec" > "$(DIR)/rpmbuild/SPECS/$(RPM_APP).spec"; \
	fi
	@## Сборка RPM пакета.
	@RPM_OS="$(RPM_OS)" rpmbuild \
		--target x86_64 \
		--define "debug_package %{nil}" \
		--define "_topdir $(DIR)/rpmbuild" \
		--define "_app_version_number $(RPMVERN)" \
		--define "_app_version_build $(RPMVERB)" \
		-bb "$(DIR)/rpmbuild/SPECS/$(RPM_APP).spec"
endif
.PHONY: rpm

## Создание директорий миграций.
migration-mkdir:
.PHONY: migration-mkdir

## Команды инструментов миграций.
migration-commands:
.PHONY: migration-commands

## Помощь по дополнительным командам проекта.
define PROJECT_HELP
	@echo "    build                - Компиляция приложения."
	@echo "    kill                 - Принудительное завершение процесса приложения."
	@echo "    version              - Вывод на экран версии приложения."
	@echo "    rpm                  - Создание RPM пакета."
endef
export PROJECT_HELP
