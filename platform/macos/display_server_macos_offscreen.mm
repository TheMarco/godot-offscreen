/**************************************************************************/
/*  display_server_macos_offscreen.mm                                     */
/**************************************************************************/
/*                         This file is part of:                          */
/*                             GODOT ENGINE                               */
/*                        https://godotengine.org                         */
/**************************************************************************/
/* Copyright (c) 2014-present Godot Engine contributors (see AUTHORS.md). */
/* Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.                  */
/*                                                                        */
/* Permission is hereby granted, free of charge, to any person obtaining  */
/* a copy of this software and associated documentation files (the        */
/* "Software"), to deal in the Software without restriction, including    */
/* without limitation the rights to use, copy, modify, merge, publish,    */
/* distribute, sublicense, and/or sell copies of the Software, and to     */
/* permit persons to whom the Software is furnished to do so, subject to  */
/* the following conditions:                                              */
/*                                                                        */
/* The above copyright notice and this permission notice shall be         */
/* included in all copies or substantial portions of the Software.        */
/*                                                                        */
/* THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,        */
/* EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF     */
/* MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. */
/* IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY   */
/* CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,   */
/* TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE      */
/* SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.                 */
/**************************************************************************/

#import "display_server_macos_offscreen.h"

#include "core/os/os.h"

#ifdef GLES3_ENABLED
#import "gl_manager_macos_legacy.h"

#include "drivers/gles3/rasterizer_gles3.h"
#endif

#ifdef RD_ENABLED
#include "servers/rendering/renderer_rd/renderer_compositor_rd.h"
#include "servers/rendering/rendering_device.h"

#ifdef METAL_ENABLED
#include "drivers/metal/rendering_context_driver_metal.h"
#endif
#ifdef VULKAN_ENABLED
#include "drivers/vulkan/rendering_context_driver_vulkan.h"
#endif
#endif

void DisplayServerMacOSOffscreen::register_offscreen_driver() {
	register_create_function("offscreen", create_func, get_rendering_drivers_func);
}

Vector<String> DisplayServerMacOSOffscreen::get_rendering_drivers_func() {
	Vector<String> drivers;
#ifdef METAL_ENABLED
	drivers.push_back("metal");
#endif
#ifdef VULKAN_ENABLED
	drivers.push_back("vulkan");
#endif
#ifdef GLES3_ENABLED
	drivers.push_back("opengl3");
#endif
	return drivers;
}

DisplayServer *DisplayServerMacOSOffscreen::create_func(const String &p_rendering_driver, DisplayServerEnums::WindowMode p_mode, DisplayServerEnums::VSyncMode p_vsync_mode, uint32_t p_flags, const Vector2i *p_position, const Vector2i &p_resolution, int p_screen, DisplayServerEnums::Context p_context, int64_t p_parent_window, Error &r_error) {
	DisplayServerMacOSOffscreen *server = memnew(DisplayServerMacOSOffscreen);
	r_error = server->initialize(p_rendering_driver, p_resolution);
	return server;
}

Error DisplayServerMacOSOffscreen::initialize(const String &p_rendering_driver, const Size2i &p_resolution) {
	size = p_resolution;

#ifdef GLES3_ENABLED
	if (p_rendering_driver == "opengl3") {
		// A context without a view can render into the viewport's framebuffer.
		gl_manager = memnew(GLManagerLegacy_MacOS);
		Error err = gl_manager->initialize();
		ERR_FAIL_COND_V(err != OK, err);
		err = gl_manager->window_create(DisplayServerEnums::MAIN_WINDOW_ID, nil, size.x, size.y);
		ERR_FAIL_COND_V(err != OK, err);
		RasterizerGLES3::make_current(true);
		return OK;
	}
#endif

#ifdef RD_ENABLED
#ifdef METAL_ENABLED
	if (p_rendering_driver == "metal") {
		rendering_context = memnew(RenderingContextDriverMetal);
	}
#endif
#ifdef VULKAN_ENABLED
	if (p_rendering_driver == "vulkan") {
		rendering_context = memnew(RenderingContextDriverVulkan);
	}
#ifndef METAL_ENABLED
	// Projects default to Metal on macOS, including on Intel Macs.
	if (p_rendering_driver == "metal") {
		OS::get_singleton()->set_current_rendering_driver_name("vulkan", OS::RENDERING_SOURCE_FALLBACK);
		rendering_context = memnew(RenderingContextDriverVulkan);
	}
#endif
#endif
	if (rendering_context) {
		Error err = rendering_context->initialize();
		ERR_FAIL_COND_V(err != OK, err);

		// The main device owns the frame queue, but needs no layer or swap chain.
		rendering_device = memnew(RenderingDevice);
		err = rendering_device->initialize(rendering_context, DisplayServerEnums::MAIN_WINDOW_ID);
		ERR_FAIL_COND_V(err != OK, err);
		RendererCompositorRD::make_current();
		return OK;
	}
#endif
	ERR_FAIL_V_MSG(ERR_UNAVAILABLE, vformat("Rendering driver '%s' does not support offscreen rendering.", p_rendering_driver));
}

void DisplayServerMacOSOffscreen::window_set_size(const Size2i p_size, DisplayServerEnums::WindowID p_window) {
	if (size == p_size) {
		return;
	}
	size = p_size;
	if (rect_changed_callback.is_valid()) {
		rect_changed_callback.call(Rect2i(Point2i(), size));
	}
}

void DisplayServerMacOSOffscreen::gl_window_make_current(DisplayServerEnums::WindowID p_window_id) {
#ifdef GLES3_ENABLED
	if (gl_manager) {
		gl_manager->window_make_current(p_window_id);
	}
#endif
}

void DisplayServerMacOSOffscreen::release_rendering_thread() {
#ifdef GLES3_ENABLED
	if (gl_manager) {
		gl_manager->release_current();
	}
#endif
}

DisplayServerMacOSOffscreen::~DisplayServerMacOSOffscreen() {
#ifdef RD_ENABLED
	if (rendering_device) {
		memdelete(rendering_device);
	}
	if (rendering_context) {
		memdelete(rendering_context);
	}
#endif
#ifdef GLES3_ENABLED
	if (gl_manager) {
		memdelete(gl_manager);
	}
#endif
}
