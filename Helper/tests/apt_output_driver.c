// SPDX-License-Identifier: Apache-2.0
//
// Runs the helper's simulate and apply with a test jailbreak root, so that
// scripts/test-apt-output.sh can check what apt says reaches Codling. It
// includes the helper with its main renamed, so that the static functions
// are in reach.
//
//   apt_output_driver ROOT APT_CONFIG simulate OPERATION...
//   apt_output_driver ROOT APT_CONFIG apply OPERATION...
//
// ROOT holds Applications/Codling.app/codling-helper and usr/bin/apt-get;
// apt reads the configuration in the file APT_CONFIG.

#include <limits.h>

// apt reads the tests' configuration: the helper itself passes apt no
// environment of its caller.
static char test_apt_config[PATH_MAX + 16] = "APT_CONFIG=/dev/null";
#define codling_test_environment test_apt_config

#define main codling_helper_main
#include "../codling-helper.c"
#undef main

static const char *test_root = "";

// The helper finds the jailbreak root from where it is installed.
int _NSGetExecutablePath(char *buffer, uint32_t *size) {
    int length = snprintf(buffer, *size, "%s%s", test_root, app_suffix);
    return length > 0 && (uint32_t)length < *size ? 0 : -1;
}

int main(int argc, char **argv) {
    if (argc < 5) {
        fputs("usage: apt_output_driver ROOT APT_CONFIG simulate|apply OPERATION...\n", stderr);
        return 64;
    }
    test_root = argv[1];
    snprintf(test_apt_config, sizeof test_apt_config, "APT_CONFIG=%s", argv[2]);
    if (strcmp(argv[3], "simulate") == 0) {
        return simulate(argc - 4, argv + 4);
    }
    if (strcmp(argv[3], "apply") == 0) {
        return install(argc - 4, argv + 4, 0);
    }
    fputs("The command is simulate or apply.\n", stderr);
    return 64;
}
