#include <android/log.h>
#include <android_native_app_glue.h>

// Define a tag for logging
#define LOGI(...) ((void)__android_log_print(ANDROID_LOG_INFO, "nativeapp", __VA_ARGS__))
#define LOGW(...) ((void)__android_log_print(ANDROID_LOG_WARN, "nativeapp", __VA_ARGS__))

void handle_cmd(android_app* app, int32_t cmd) {
    switch (cmd) {
        case APP_CMD_INIT_WINDOW:
            LOGI("Window initialized");
            break;
        case APP_CMD_TERM_WINDOW:
            LOGI("Window terminated");
            break;
        default:
            LOGW("Unknown command: %d", cmd);
    }
}

// Main entry point of the native activity
void android_main(struct android_app* state) {
    app_dummy();  // Required for the NDK to link properly
    state->onAppCmd = handle_cmd;

    LOGI("NativeActivity started");

    while (1) {
        int events;
        android_poll_source* source;

        // Process all pending events
        while (ALooper_pollAll(0, nullptr, &events, (void**)&source) >= 0) {
            if (source != nullptr) {
                source->process(state, source);
            }

            // Exit the loop if the app is exiting
            if (state->destroyRequested != 0) {
                LOGI("Exiting NativeActivity");
                return;
            }
        }
    }
}