// SPDX-License-Identifier: Apache-2.0
//
// Tests burrow-report: a report name is a file name, never a path, an
// option or a pattern; the report comes back whole, with burrowctl's
// status; and one too large to pass on is an error, not a cut report. It
// includes the helper with its main renamed, so that the static functions
// are in reach, and runs a burrowctl of its own from a jailbreak root in a
// temporary directory.

#define main codling_helper_main
#include "../codling-helper.c"
#undef main

int _NSGetExecutablePath(char *buffer, uint32_t *size) {
    (void)buffer;
    (void)size;
    return -1;
}

static int failures, checks;

static void expect(int condition, const char *what) {
    checks++;
    if (!condition) {
        failures++;
        fprintf(stderr, "not ok: %s\n", what);
    }
}

struct outcome {
    int status;
    char *output;
};

// Runs burrow_report_from in a child, as the helper's process would, and
// collects what it prints.
static struct outcome report(const char *root, const char *name) {
    int ends[2];
    struct outcome outcome = { -1, NULL };
    if (pipe(ends) != 0) {
        return outcome;
    }
    fflush(stdout);
    pid_t child = fork();
    if (child == 0) {
        close(ends[0]);
        dup2(ends[1], STDOUT_FILENO);
        int null = open("/dev/null", O_WRONLY);
        dup2(null, STDERR_FILENO);
        int status = burrow_report_from(root, name);
        fflush(stdout);
        _exit(status);
    }
    close(ends[1]);
    size_t size = 0, capacity = 1 << 16;
    char *text = malloc(capacity);
    for (;;) {
        if (size + 4096 + 1 > capacity) {
            capacity *= 2;
            text = realloc(text, capacity);
        }
        ssize_t got = read(ends[0], text + size, 4096);
        if (got < 0 && errno == EINTR) {
            continue;
        }
        if (got <= 0) {
            break;
        }
        size += (size_t)got;
    }
    text[size] = '\0';
    close(ends[0]);
    int raw = 0;
    while (waitpid(child, &raw, 0) < 0 && errno == EINTR) {
    }
    outcome.status = WIFEXITED(raw) ? WEXITSTATUS(raw) : -1;
    outcome.output = text;
    return outcome;
}

int main(void) {
    expect(valid_report_name("SpringBoard-2026-12-23-213300.ips"), "a report's file name is a name");
    expect(valid_report_name("SpringBoard-2026-12-23-213300-2.ips"), "and one the crash log numbered");
    expect(!valid_report_name(""), "an empty name is not");
    expect(!valid_report_name("*"), "a pattern is not");
    expect(!valid_report_name("../crashes.plist"), "a path out of the reports is not");
    expect(!valid_report_name("reports/a.ips"), "a path is not");
    expect(!valid_report_name(".hidden.ips"), "a hidden file is not");
    expect(!valid_report_name("--help"), "an option is not");
    expect(!valid_report_name("a\nb.ips"), "a name over two lines is not");

    char root[] = "/tmp/codling-report-XXXXXX";
    if (!mkdtemp(root)) {
        perror("mkdtemp");
        return 1;
    }
    char path[PATH_MAX];
    snprintf(path, sizeof path, "%s/usr", root);
    mkdir(path, 0755);
    snprintf(path, sizeof path, "%s/usr/bin", root);
    mkdir(path, 0755);
    snprintf(path, sizeof path, "%s/usr/bin/burrowctl", root);
    // burrowctl report: the report named small.ips, a report larger than
    // the helper passes on, and nothing for any other name.
    FILE *script = fopen(path, "w");
    fputs("#!/bin/sh\n"
          "[ \"$1\" = report ] || exit 2\n"
          "case \"$2\" in\n"
          "small.ips) printf '{\"bug_type\":\"309\"}\\n{\\n  \"procName\" : \"SpringBoard\"\\n}\\n' ;;\n"
          "large.ips) head -c 1100000 /dev/zero | tr '\\\\0' x ;;\n"
          "*) echo \"burrowctl: the crash log keeps no report named $2\" >&2; exit 1 ;;\n"
          "esac\n",
          script);
    fclose(script);
    chmod(path, 0755);

    struct outcome small = report(root, "small.ips");
    expect(small.status == 0, "a report comes back");
    expect(strcmp(small.output,
                  "{\"status\":0,\"output\":\"{\\\"bug_type\\\":\\\"309\\\"}\\n{\\n  \\\"procName\\\" : "
                  "\\\"SpringBoard\\\"\\n}\\n\"}\n") == 0,
           "whole, with burrowctl's status");
    free(small.output);

    struct outcome missing = report(root, "missing.ips");
    expect(missing.status == 0 && strstr(missing.output, "{\"status\":1,") == missing.output &&
               strstr(missing.output, "keeps no report named missing.ips") != NULL,
           "a report the crash log does not keep comes back as burrowctl's error");
    free(missing.output);

    struct outcome large = report(root, "large.ips");
    expect(large.status == 1 && strstr(large.output, "{\"error\":\"The crash report is too large") == large.output,
           "a report too large to pass on is an error, not a cut report");
    free(large.output);

    struct outcome path_name = report(root, "../usr/bin/burrowctl");
    expect(path_name.status == 64 && strstr(path_name.output, "{\"error\":") == path_name.output,
           "a path is refused before burrowctl runs");
    free(path_name.output);

    snprintf(path, sizeof path, "rm -rf '%s'", root);
    if (system(path) != 0) {
        fprintf(stderr, "could not remove %s\n", root);
    }
    printf("%d checks, %d failed\n", checks, failures);
    return failures ? 1 : 0;
}
