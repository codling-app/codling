// SPDX-License-Identifier: Apache-2.0
//
// Runs the helper's update-lists with a test jailbreak root, so that
// scripts/test-update-lists.sh can check, with a real apt, which sources apt
// reads. It includes the helper with its main renamed, and runs the helper's
// own command line.
//
//   update_lists_driver ROOT APT_CONFIG [URI...]
//
// ROOT holds Applications/Codling.app/codling-helper, usr/bin/apt-get and
// etc/apt; apt reads the configuration in the file APT_CONFIG.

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
    if (argc < 3) {
        fputs("usage: update_lists_driver ROOT APT_CONFIG [URI...]\n", stderr);
        return 64;
    }
    test_root = argv[1];
    snprintf(test_apt_config, sizeof test_apt_config, "APT_CONFIG=%s", argv[2]);
    // codling-helper update-lists [URI...]
    argv[1] = "codling-helper";
    argv[2] = "update-lists";
    return codling_helper_main(argc - 1, argv + 1);
}
