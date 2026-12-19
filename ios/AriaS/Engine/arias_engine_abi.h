/* AriaS Native Engine Host ABI v3 header.
 * Defines the C interface used by the iOS host to dynamically load engine frameworks.
 */
#ifndef ARIAS_ENGINE_ABI_H
#define ARIAS_ENGINE_ABI_H

#include <stdarg.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>
#include <stdint.h>
#include <stddef.h>

#define AriaSEngineABI_VERSION 3
#define AriaSEngineANDROID_CONTEXT_VERSION 1

#define AriaSEngineMAX_CONFIG_FIELDS 128

#define AriaSEngineMAX_CONFIG_TEXT 4096

#define AriaSEngineVALUE_BOOL 1

#define AriaSEngineVALUE_INTEGER 2

#define AriaSEngineVALUE_NUMBER 3

#define AriaSEngineVALUE_STRING 4

#define AriaSEngineVALUE_ENUM 5

#define AriaSEngineMAX_CONFIG_DESCRIPTION 512

#define AriaSEngineMAX_CHOICE_LABEL 64

#define AriaSEngineMAX_CONFIG_UNIT 16

#define AriaSEngineCONFIG_FLAG_FILE_PATH 1

#define AriaSEngineCONFIG_FLAG_DIRECTORY_PATH 2

#define AriaSEngineCONFIG_FLAG_ADVANCED 4

#define AriaSEngineCONFIG_FLAG_GAME_RELATIVE 8

#define AriaSEngineCAP_CPU_SURFACE 1

#define AriaSEngineCAP_TEXT_HOOK 4

#define AriaSEngineCAP_LIVE_CONFIGURATION 8

#define AriaSEngineCAP_RENDER_EXTENT 16

/**
 * Text replacement uses the nonblocking v1 host service. Requires CAP_TEXT_HOOK.
 * CAP_TEXT_HOOK without this bit explicitly selects synchronous replacement.
 */
#define AriaSEngineCAP_ASYNC_TEXT 32

#define AriaSEngineMAX_DISPLAY_NAME_BYTES 64

#define AriaSEngineMAX_RENDER_EXTENT 16384

#define AriaSEngineRENDER_PRESERVE_ASPECT 1

#define AriaSEngineINPUT_KEY 1

#define AriaSEngineINPUT_POINTER_MOVE 2

#define AriaSEngineINPUT_POINTER_BUTTON 3

#define AriaSEngineINPUT_WHEEL 4

#define AriaSEngineINPUT_WINDOW 5

#define AriaSEngineINPUT_POINTER_CANCEL 6

#define AriaSEngineINPUT_POINTER_CANCEL_VERSION 1

#define AriaSEngineBUTTON_PRIMARY 1

#define AriaSEngineBUTTON_SECONDARY 2

#define AriaSEngineBUTTON_MIDDLE 3

#define AriaSEngineCONTROL_PAUSE 1

#define AriaSEngineCONTROL_RESUME 2

#define AriaSEngineCONTROL_RETRY 3

#define AriaSEngineSESSION_RUNNING 1

#define AriaSEngineSESSION_PAUSED 2

#define AriaSEngineSESSION_WAITING 3

#define AriaSEngineSESSION_FAILED 4

#define AriaSEngineSESSION_FINISHED 5

/**
 * Only a retained, retry-safe operation may set this flag in SESSION_FAILED.
 * Panic and fatal native failures leave it clear; Host offers End only.
 */
#define AriaSEngineSESSION_CAN_RETRY 1

#define AriaSEngineMODULE_OWNER_VERSION 1

#define AriaSEngineLOG_ERROR 1

#define AriaSEngineLOG_WARN 2

#define AriaSEngineLOG_INFO 3

#define AriaSEngineLOG_DEBUG 4

#define AriaSEngineLOG_TRACE 5

#define AriaSEngineFIELD_TEXT 1

#define AriaSEngineFIELD_I64 2

#define AriaSEngineFIELD_U64 3

#define AriaSEngineFIELD_F64 4

#define AriaSEngineFIELD_BOOL 5

#define AriaSEngineTEXT_DIALOGUE 1

#define AriaSEngineTEXT_SPEAKER 2

#define AriaSEngineTEXT_CHOICE 3

#define AriaSEngineWINDOW_TITLE 1

#define AriaSEngineWINDOW_FULLSCREEN 2

#define AriaSEngineWINDOW_ICON 3

#define AriaSEngineWINDOW_POINTER 4

#define AriaSEngineWINDOW_MODAL 5

#define AriaSEngineWINDOW_SIZE 6

#define AriaSEngineWINDOW_POSITION 7

/**
 * flags is exactly 0/1; Host reports actual state using matching result bit.
 */
#define AriaSEngineWINDOW_VISIBILITY 8

#define AriaSEngineWINDOW_MINIMIZED 9

/**
 * Read actual window state without mutation. flags must be zero; inspect result valid_fields.
 */
#define AriaSEngineWINDOW_QUERY_STATE 10

#define AriaSEngineMODAL_TEXT_INPUT 1

#define AriaSEngineMAX_MODAL_TEXT 65536

#define AriaSEngineMAX_MODAL_BUTTONS 16

#define AriaSEngineMAX_MODAL_BUTTON_LABEL 256

#define AriaSEngineWINDOW_RESULT_MODAL 1

#define AriaSEngineWINDOW_RESULT_SIZE 2

#define AriaSEngineWINDOW_RESULT_POSITION 4

#define AriaSEngineWINDOW_RESULT_MODE 8

#define AriaSEngineWINDOW_RESULT_VISIBILITY 16

#define AriaSEngineWINDOW_RESULT_MINIMIZED 32

#define AriaSEngineFULLSCREEN_WINDOWED 0

#define AriaSEngineFULLSCREEN_BORDERLESS 1

#define AriaSEngineFULLSCREEN_EXCLUSIVE 2

#define AriaSEnginePOINTER_SET_POSITION 1

#define AriaSEnginePOINTER_SET_VISIBILITY 2

#define AriaSEnginePOINTER_VISIBLE 4

#define AriaSEnginePOINTER_SET_AUTOHIDE 8

#define AriaSEnginePOINTER_SET_X 16

#define AriaSEnginePOINTER_SET_Y 32

#define AriaSEngineSESSION_MENU_VERSION 1

/**
 * Core-defined control commands start here; built-in CONTROL_* stay below.
 */
#define AriaSEngineCONTROL_CORE_BASE 4096

#define AriaSEngineSESSION_MENU_MAX_ITEMS 16

#define AriaSEngineSESSION_MENU_LABEL_MAX 64

#define AriaSEngineMENU_ICON_GENERIC 0

#define AriaSEngineMENU_ICON_QUICK_SAVE 1

#define AriaSEngineMENU_ICON_QUICK_LOAD 2

#define AriaSEngineMENU_ICON_SAVE 3

#define AriaSEngineMENU_ICON_LOAD 4

#define AriaSEngineMENU_ICON_AUTO 5

#define AriaSEngineMENU_ICON_SKIP 6

#define AriaSEngineMENU_ICON_BACKLOG 7

#define AriaSEngineMENU_ICON_SETTINGS 8

#define AriaSEngineSURFACE_CPU 1

#define AriaSEnginePIXEL_RGBA8 1

#define AriaSEnginePIXEL_BGRA8 2

#define AriaSEngineCOLOR_SRGB 1

#define AriaSEngineCOLOR_LINEAR_SRGB 2

#define AriaSEngineALPHA_OPAQUE 1

#define AriaSEngineALPHA_IGNORED 2

#define AriaSEngineALPHA_STRAIGHT 3

#define AriaSEngineALPHA_PREMULTIPLIED 4

#define AriaSEngineROWS_TOP_DOWN 1

#define AriaSEngineROWS_BOTTOM_UP 2

#define AriaSEngineFRAME_PENDING 0

#define AriaSEngineFRAME_READY 1

#define AriaSEngineFRAME_UNCHANGED 2

#define AriaSEngineMAX_FRAME_BYTES ((512 * 1024) * 1024)

typedef int32_t AriaSEngineStatus;

typedef struct AriaSEngineHeader {
  uint32_t size;
  uint32_t version;
} AriaSEngineHeader;

/**
 * Borrowed bytes. Null is permitted only for an empty span. The owner keeps
 * storage immutable and alive for the whole call (descriptors: library life).
 */
typedef struct AriaSEngineBytes {
  const uint8_t *data;
  size_t len;
} AriaSEngineBytes;

typedef struct AriaSEngineLogField {
  struct AriaSEngineBytes name;
  uint32_t kind;
  uint32_t reserved;
  struct AriaSEngineBytes text;
  int64_t signed_;
  uint64_t unsigned_;
  double number;
} AriaSEngineLogField;

typedef struct AriaSEngineLogRecord {
  uint32_t level;
  uint32_t dropped_fields;
  /**
   * Empty targets identify unstructured native logs; the sink names them.
   */
  struct AriaSEngineBytes target;
  /**
   * May be empty for native logging systems without structured event names.
   */
  struct AriaSEngineBytes event;
  struct AriaSEngineBytes message;
  const struct AriaSEngineLogField *fields;
  size_t field_count;
} AriaSEngineLogRecord;

/**
 * Installed before descriptor/probe/open; sink storage lives until process exit.
 * Callback is thread-safe; all spans are borrowed only for this invocation.
 */
typedef struct AriaSEngineDiagnostics {
  struct AriaSEngineHeader header;
  void *context;
  void (*emit)(void*, const struct AriaSEngineLogRecord*);
  void (*flush)(void*);
} AriaSEngineDiagnostics;

/**
 * Caller-owned error output. Every failure supplies a stable diagnostic code;
 * status remains machine-readable even when the optional error pointer is null.
 */
typedef struct AriaSEngineError {
  uint32_t code_len;
  uint32_t message_len;
  uint8_t code[128];
  uint8_t message[512];
} AriaSEngineError;

/**
 * Only the member selected by `kind` is meaningful. Boolean uses integer 0/1.
 * Reserved members must be zero; no Rust enum or owning string crosses the ABI.
 */
typedef struct AriaSEngineConfigValue {
  uint32_t kind;
  uint32_t reserved;
  int64_t integer;
  double number;
  struct AriaSEngineBytes text;
} AriaSEngineConfigValue;

/**
 * Path flags apply only to STRING fields and are mutually exclusive;
 * GAME_RELATIVE requires one of them. `choice_labels` is null when
 * `choice_count` is zero, otherwise exactly `choice_count` user-visible labels
 * parallel to `choices`. `step` is 0 for none, a positive finite value for
 * NUMBER, or an integral value of at least 1 for INTEGER.
 */
typedef struct AriaSEngineConfigField {
  struct AriaSEngineBytes id;
  struct AriaSEngineBytes label;
  struct AriaSEngineBytes group;
  struct AriaSEngineConfigValue default_value;
  int64_t integer_min;
  int64_t integer_max;
  double number_min;
  double number_max;
  uint32_t max_bytes;
  uint32_t flags;
  const struct AriaSEngineBytes *choices;
  size_t choice_count;
  struct AriaSEngineBytes description;
  const struct AriaSEngineBytes *choice_labels;
  double step;
  struct AriaSEngineBytes unit;
} AriaSEngineConfigField;

typedef struct AriaSEngineExtent {
  uint32_t width;
  uint32_t height;
} AriaSEngineExtent;

/**
 * Render extents a core accepts in `OpenRequest.render_extent`. All members
 * are zero unless the descriptor declares `CAP_RENDER_EXTENT`. A zero
 * `default` means the core's native raster size.
 */
typedef struct AriaSEngineRenderExtentSupport {
  struct AriaSEngineExtent min;
  struct AriaSEngineExtent max;
  struct AriaSEngineExtent default_;
  uint32_t flags;
  uint32_t reserved;
} AriaSEngineRenderExtentSupport;

/**
 * `display_name` is the emulator name and `family_name` the engine name shown
 * to users; both are 1..=64 UTF-8 bytes without control characters.
 */
typedef struct AriaSEngineDescriptor {
  struct AriaSEngineHeader header;
  struct AriaSEngineBytes family_id;
  struct AriaSEngineBytes plugin_id;
  struct AriaSEngineBytes version;
  uint64_t capabilities;
  const struct AriaSEngineBytes *formats;
  size_t format_count;
  const struct AriaSEngineConfigField *configuration;
  size_t configuration_count;
  struct AriaSEngineBytes display_name;
  struct AriaSEngineBytes family_name;
  struct AriaSEngineRenderExtentSupport render;
} AriaSEngineDescriptor;

/**
 * Probe strings borrow module storage until the next ordinary module call.
 * Manager copies bounded metadata before making that call. NO_MATCH is normal.
 */
typedef struct AriaSEngineProbeResult {
  struct AriaSEngineBytes game_id;
  struct AriaSEngineBytes format;
  uint32_t confidence_permyriad;
  uint32_t reserved;
} AriaSEngineProbeResult;

typedef struct AriaSEngineConfigEntry {
  struct AriaSEngineBytes id;
  struct AriaSEngineConfigValue value;
} AriaSEngineConfigEntry;

typedef struct AriaSEngineWindowState {
  uint32_t drawable_width;
  uint32_t drawable_height;
  double scale_factor;
  uint32_t focused;
  uint32_t suspended;
} AriaSEngineWindowState;

typedef struct AriaSEngineTextItem {
  uint64_t id;
  uint32_t kind;
  uint32_t reserved;
  struct AriaSEngineBytes text;
} AriaSEngineTextItem;

typedef struct AriaSEngineTextRequest {
  uint64_t session_epoch;
  uint64_t context_epoch;
  uint64_t request_id;
  const struct AriaSEngineTextItem *items;
  size_t item_count;
} AriaSEngineTextRequest;

typedef struct AriaSEngineTextRange {
  uint64_t id;
  size_t offset;
  size_t len;
} AriaSEngineTextRange;

/**
 * Caller provides text and item storage. On CAPACITY, required capacities are
 * returned and the same request ID is retried without executing Luau/network
 * twice. Host retains exactly one result until acknowledge or cancellation.
 */
typedef struct AriaSEngineTextResult {
  uint8_t *bytes;
  size_t byte_capacity;
  size_t byte_count;
  struct AriaSEngineTextRange *items;
  size_t item_capacity;
  size_t item_count;
} AriaSEngineTextResult;

typedef struct AriaSEngineTextService {
  void *context;
  AriaSEngineStatus (*request)(void*,
                             const struct AriaSEngineTextRequest*,
                             struct AriaSEngineTextResult*,
                             struct AriaSEngineError*);
  AriaSEngineStatus (*acknowledge)(void*, uint64_t, uint64_t, uint64_t);
  /**
   * Independent native cancellation, never queued behind the Luau VM.
   */
  void (*invalidate)(void*, uint64_t, uint64_t);
} AriaSEngineTextService;

typedef struct AriaSEngineWindowButton {
  uint32_t id;
  uint32_t reserved;
  struct AriaSEngineBytes label;
} AriaSEngineWindowButton;

/**
 * Typed bounded platform request; interpretation is selected by `kind`.
 * Window titles <=4096 bytes; modal caption/message/input <=65536 bytes.
 * Icons are <=256x256 tightly packed RGBA8. Modal buttons are <=16 items
 * with <=256-byte labels. MODAL_TEXT_INPUT distinguishes empty input from
 * a message-only dialog. Cancellation returns CANCELLED, not a button answer.
 * Modal buttons are explicit IDs; Host never invents an answer headlessly.
 * QUERY_STATE returns only fields the native platform can actually observe.
 * Focus/suspension must never be substituted for fullscreen/minimized state.
 * FULLSCREEN flags select one FULLSCREEN_* mode; exclusive width/height
 * request an exact physical display mode. Unsupported modes fail explicitly.
 * POINTER flags select independent properties; x/y use the logical stage.
 * SET_POSITION supplies both coordinates; SET_X/SET_Y preserve the other
 * coordinate. Do not combine SET_POSITION with the individual coordinate bits.
 * SIZE uses physical client pixels; POSITION uses physical screen coordinates.
 * These requests alter Host output O, never the core's raster R.
 */
typedef struct AriaSEngineWindowRequest {
  uint64_t session_epoch;
  uint64_t context_epoch;
  uint64_t request_id;
  uint32_t kind;
  uint32_t flags;
  struct AriaSEngineBytes text;
  struct AriaSEngineBytes pixels;
  uint32_t width;
  uint32_t height;
  int32_t x;
  int32_t y;
  uint64_t autohide_ms;
  const struct AriaSEngineWindowButton *buttons;
  size_t button_count;
  struct AriaSEngineBytes caption;
  struct AriaSEngineBytes initial_text;
} AriaSEngineWindowRequest;

/**
 * Caller-owned output, initialized before request; service preserves data and
 * capacity and writes only initialized UTF-8 bytes and len. Input dialogs
 * require capacity >= MAX_MODAL_TEXT before displaying UI; insufficient
 * capacity returns CAPACITY without displaying or consuming a user answer.
 */
typedef struct AriaSEngineTextBuffer {
  uint8_t *data;
  size_t capacity;
  size_t len;
} AriaSEngineTextBuffer;

typedef struct AriaSEngineWindowResult {
  uint32_t selected_button;
  uint32_t reserved;
  uint32_t valid_fields;
  uint32_t fullscreen;
  uint32_t width;
  uint32_t height;
  int32_t x;
  int32_t y;
  struct AriaSEngineTextBuffer input;
  uint32_t visible;
  uint32_t minimized;
} AriaSEngineWindowResult;

typedef struct AriaSEngineWindowService {
  void *context;
  AriaSEngineStatus (*request)(void*,
                             const struct AriaSEngineWindowRequest*,
                             struct AriaSEngineWindowResult*,
                             struct AriaSEngineError*);
  void (*invalidate)(void*, uint64_t, uint64_t);
} AriaSEngineWindowService;

/**
 * Host-owned cancellation exists before open returns a Session. It is required
 * even without text/window services; return 1 when this session epoch is
 * cancelled, 0 otherwise. The callback must be nonblocking and thread-safe.
 */
typedef struct AriaSEngineCancellationService {
  void *context;
  uint32_t (*is_cancelled)(void*, uint64_t);
} AriaSEngineCancellationService;

/**
 * Services copied during open. Cancellation is required; text/window are
 * optional. Context objects stay alive until failed open or close returns.
 * Host cancellation also wakes its blocked services; core checks cancellation
 * between initialization stages and native work, including before open returns.
 */
typedef struct AriaSEngineHostServices {
  struct AriaSEngineHeader header;
  struct AriaSEngineTextService text;
  struct AriaSEngineWindowService window;
  struct AriaSEngineCancellationService cancellation;
} AriaSEngineHostServices;

typedef void *AriaSEngineModuleOwner;

typedef struct AriaSEngineOpenRequest {
  struct AriaSEngineHeader header;
  struct AriaSEngineBytes game_path;
  uint64_t session_epoch;
  const struct AriaSEngineConfigEntry *configuration;
  size_t configuration_count;
  struct AriaSEngineWindowState window;
  struct AriaSEngineHostServices host;
  /**
   * Opaque owner from the negotiated module-owner extension, or null when
   * the core has no cross-session owner extension.
   */
  AriaSEngineModuleOwner module_owner;
  /**
   * 0x0 selects the core default. Nonzero values require
   * `CAP_RENDER_EXTENT` and must lie within the declared min/max; otherwise
   * open fails with INVALID_ARGUMENT.
   */
  struct AriaSEngineExtent render_extent;
} AriaSEngineOpenRequest;

typedef void *AriaSEngineSessionHandle;

typedef struct AriaSEngineSurfaceInfo {
  uint32_t kind;
  uint32_t pixel_format;
  uint32_t color;
  uint32_t alpha;
  uint32_t rows;
  struct AriaSEngineExtent logical;
  struct AriaSEngineExtent raster;
  uint64_t stride;
} AriaSEngineSurfaceInfo;

typedef struct AriaSEngineOpenResult {
  AriaSEngineSessionHandle session;
  uint64_t context_epoch;
  uint64_t output_epoch;
  struct AriaSEngineSurfaceInfo surface;
} AriaSEngineOpenResult;

typedef struct AriaSEngineFrameIdentity {
  uint64_t session_epoch;
  uint64_t output_epoch;
  uint64_t generation;
} AriaSEngineFrameIdentity;

/**
 * Pointer coordinates are pixels in `displayed` frame, not window or logical
 * stage coordinates. Core applies its own frame-to-game/UI mapping once.
 * INPUT_POINTER_CANCEL ends the named button without a click. Query extension
 * "arias.engine.input_pointer_cancel" version 1 for an ABI v3 AriaSEngineHeader.
 * Physical keys use winit code names (KeyA, Digit1, Equal, Backquote, Enter).
 * Logical keys contain actual UTF-8 characters or named keys (Enter, Escape),
 * never Debug wrappers/control characters. Wheel x/y are fractional line
 * detents, not pixels. pressed/repeat and window booleans are exactly 0 or 1.
 */
typedef struct AriaSEngineInputEvent {
  uint32_t kind;
  uint32_t pressed;
  uint32_t repeat;
  uint32_t button;
  struct AriaSEngineBytes physical_key;
  struct AriaSEngineBytes logical_key;
  double x;
  double y;
  struct AriaSEngineFrameIdentity displayed;
  struct AriaSEngineWindowState window;
} AriaSEngineInputEvent;

typedef struct AriaSEngineSessionState {
  uint32_t state;
  uint32_t flags;
  uint64_t context_epoch;
  uint64_t output_epoch;
  struct AriaSEngineError error;
} AriaSEngineSessionState;

/**
 * One independently owned immutable lease. Return it exactly once, after the
 * actual upload API no longer reads the source. The CPU owner and release
 * callback remain valid after session close; release must never access a VM,
 * device, window, session or host callback. No pixel scans are required.
 */
typedef struct AriaSEngineCpuLease {
  struct AriaSEngineBytes pixels;
  void *owner;
  void (*release)(void*);
} AriaSEngineCpuLease;

typedef struct AriaSEngineFrameSurface {
  uint32_t state;
  uint32_t reserved;
  struct AriaSEngineFrameIdentity identity;
  uint64_t timestamp_ns;
  struct AriaSEngineSurfaceInfo info;
  /**
   * Populated only for a Ready frame.
   */
  struct AriaSEngineCpuLease cpu;
} AriaSEngineFrameSurface;

/**
 * Ordinary calls are serialized by the Host. The core schedules itself; no
 * elapsed time or advance callback exists. Session panic poisons gameplay but
 * cancel/close must still perform all reachable cleanup. `close` consumes the
 * handle on every outcome and returns only after all workers and callbacks end.
 * A failed `open` leaves a null session and performs the same cleanup itself.
 * Before close, Host prevents new cancel calls and waits for in-flight cancel
 * calls to return. No call may use the consumed handle during or after close.
 * Host publishes a successful open handle under the same synchronization as
 * cancellation; if cancellation won, it cancels/closes instead of publishing.
 */
typedef struct AriaSEngineCoreApi {
  struct AriaSEngineHeader header;
  AriaSEngineStatus (*initialize)(const struct AriaSEngineDiagnostics*, struct AriaSEngineError*);
  AriaSEngineStatus (*describe)(struct AriaSEngineDescriptor*, struct AriaSEngineError*);
  AriaSEngineStatus (*probe)(struct AriaSEngineBytes,
                           struct AriaSEngineProbeResult*,
                           struct AriaSEngineError*);
  AriaSEngineStatus (*open)(const struct AriaSEngineOpenRequest*,
                          struct AriaSEngineOpenResult*,
                          struct AriaSEngineError*);
  AriaSEngineStatus (*input)(AriaSEngineSessionHandle,
                           const struct AriaSEngineInputEvent*,
                           size_t,
                           struct AriaSEngineError*);
  AriaSEngineStatus (*control)(AriaSEngineSessionHandle, uint32_t, struct AriaSEngineError*);
  AriaSEngineStatus (*state)(AriaSEngineSessionHandle, struct AriaSEngineSessionState*, struct AriaSEngineError*);
  AriaSEngineStatus (*frame)(AriaSEngineSessionHandle,
                           struct AriaSEngineFrameIdentity,
                           struct AriaSEngineFrameSurface*,
                           struct AriaSEngineError*);
  void (*cancel)(AriaSEngineSessionHandle);
  AriaSEngineStatus (*close)(AriaSEngineSessionHandle, struct AriaSEngineError*);
  /**
   * Returns a library-lifetime versioned C table, or UNSUPPORTED with null
   * output. Backend protocols are defined only with a real implementation.
   */
  AriaSEngineStatus (*extension)(struct AriaSEngineBytes, uint32_t, const void**);
} AriaSEngineCoreApi;

/**
 * Query writes null on unsupported version, otherwise returns one immutable
 * module table. It performs no IO, starts no workers and installs no logger.
 */
typedef AriaSEngineStatus (*AriaSEngineQuery)(uint32_t, const struct AriaSEngineCoreApi**);

/**
 * Optional v1 nonblocking replacement service, supplied in OpenRequestTextV1.
 * Submit copies all input before returning. Repeating an unacknowledged ID is
 * idempotent. Poll returns PENDING without waiting, or uses TextResult's
 * caller-owned buffers and CAPACITY retry rules. A completed result is retained
 * until acknowledge. Cancel drops only the matching request; a subsequent poll
 * returns CANCELLED. Invalidate advances the context and drops every old result.
 * All callbacks must return promptly; cancellation may run concurrently.
 */
typedef struct AriaSEngineAsyncTextServiceV1 {
  uint32_t version;
  uint32_t size;
  void *context;
  AriaSEngineStatus (*submit)(void*, const struct AriaSEngineTextRequest*, struct AriaSEngineError*);
  AriaSEngineStatus (*poll)(void*,
                          uint64_t,
                          uint64_t,
                          uint64_t,
                          struct AriaSEngineTextResult*,
                          struct AriaSEngineError*);
  AriaSEngineStatus (*cancel)(void*, uint64_t, uint64_t, uint64_t);
  AriaSEngineStatus (*acknowledge)(void*, uint64_t, uint64_t, uint64_t);
  void (*invalidate)(void*, uint64_t, uint64_t);
} AriaSEngineAsyncTextServiceV1;

/**
 * Additive v1 host-service extension. The base OpenRequest layout is unchanged,
 * so ABI v3 cores compiled against the base continue to work. Read this tail
 * only when base.header.size covers this entire struct. A null service disables
 * replacement; SDK-owned asynchronous cores must never fall back to sync text.
 */
typedef struct AriaSEngineOpenRequestTextV1 {
  struct AriaSEngineOpenRequest base;
  const struct AriaSEngineAsyncTextServiceV1 *text_async;
} AriaSEngineOpenRequestTextV1;

/**
 * Optional Android `CoreApi.extension` table for a dynamically loaded core.
 * Negotiate `arias.engine.android_context`, version 1; the header uses ABI v3.
 * On explicit activation, before `CoreApi.initialize`, call `initialize` with
 * a `JavaVM*` and a JNI global reference to the application context. The host
 * owns both for the life of the process. Never pass an Activity or `JNIEnv*`.
 * Repeating the call with the same pointers must succeed without reinitializing.
 */
typedef struct AriaSEngineAndroidContextV1 {
  struct AriaSEngineHeader header;
  AriaSEngineStatus (*initialize)(void*, void*, struct AriaSEngineError*);
} AriaSEngineAndroidContextV1;

/**
 * Optional ownership extension for real cross-session module resources, e.g.
 * Musica's explicit graphics Instance owner. A Host core instance creates one
 * owner after diagnostic initialization and retains it through all its sessions.
 * Other cores report UNSUPPORTED rather than constructing a dummy owner.
 *
 * create does not start a game. On error it returns null after cleanup; Host
 * also destroys a non-null failed result defensively. destroy consumes the owner
 * on every outcome, only after sessions close and callbacks finish. Both calls
 * run on the module owner thread. Libraries remain resident after destruction.
 */
typedef struct AriaSEngineModuleOwnerApi {
  struct AriaSEngineHeader header;
  AriaSEngineStatus (*create)(AriaSEngineModuleOwner*, struct AriaSEngineError*);
  AriaSEngineStatus (*destroy)(AriaSEngineModuleOwner, struct AriaSEngineError*);
} AriaSEngineModuleOwnerApi;

/**
 * One Host-invoked session control. `control` is unique and
 * `>= CONTROL_CORE_BASE`. `label` is library-lifetime UTF-8.
 */
typedef struct AriaSEngineSessionMenuItem {
  uint32_t control;
  uint32_t icon;
  struct AriaSEngineBytes label;
} AriaSEngineSessionMenuItem;

/**
 * Core-defined in-session menu. The table and labels are library-lifetime,
 * immutable, UTF-8. Invoking an item means the Host calls
 * `CoreApi.control(session, item.control)`. Controls are `>= CONTROL_CORE_BASE`
 * and unique. A core returns `INVALID_STATE` when the action is not possible
 * now; this is not a session failure.
 */
typedef struct AriaSEngineSessionMenuApi {
  struct AriaSEngineHeader header;
  const struct AriaSEngineSessionMenuItem *items;
  size_t count;
} AriaSEngineSessionMenuApi;

#define AriaSEngineOK 0

#define AriaSEngineUNSUPPORTED 1

#define AriaSEngineINVALID_ARGUMENT 2

#define AriaSEngineINVALID_STATE 3

#define AriaSEngineCAPACITY 4

#define AriaSEngineCANCELLED 5

#define AriaSEngineCORE_ERROR 6

#define AriaSEnginePANICKED 7

#define AriaSEngineNO_MATCH 8

#define AriaSEngineSTALE_CONTEXT 9

/**
 * The nonblocking text service has not completed this request.
 */
#define AriaSEnginePENDING 10

#endif  /* ARIAS_ENGINE_ABI_H */
