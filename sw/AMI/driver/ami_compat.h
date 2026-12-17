/* SPDX-License-Identifier: GPL-2.0-only */
/*
 * ami_compat.h - Kernel API compatibility switches.
 *
 * RHEL kernels backport upstream API changes without changing
 * LINUX_VERSION_CODE, so each switch also lists the first RHEL minor release
 * that carries the change. The RHEL boundaries were measured by building the
 * driver against the first and last kernel of every RHEL 8 and 9 minor release.
 */

#ifndef AMI_COMPAT_H
#define AMI_COMPAT_H

#include <linux/version.h>

#if defined(RHEL_RELEASE_CODE) && defined(RHEL_MAJOR)
#define AMI_RHEL_AT_LEAST(major, minor) \
	(RHEL_MAJOR > (major) || \
	 (RHEL_MAJOR == (major) && RHEL_RELEASE_CODE >= RHEL_RELEASE_VERSION(major, minor)))
#else
#define AMI_RHEL_AT_LEAST(major, minor) 0
#endif

/* devnode() callback takes a const struct device: 6.2, RHEL 8.9, RHEL 9.3. */
#if LINUX_VERSION_CODE >= KERNEL_VERSION(6, 2, 0) || \
	(AMI_RHEL_AT_LEAST(8, 9) && !AMI_RHEL_AT_LEAST(9, 0)) || AMI_RHEL_AT_LEAST(9, 3)
#define AMI_DEVNODE_CONST_DEV 1
#else
#define AMI_DEVNODE_CONST_DEV 0
#endif

/* class_create() takes only the name: 6.4, RHEL 9.4. */
#if LINUX_VERSION_CODE >= KERNEL_VERSION(6, 4, 0) || AMI_RHEL_AT_LEAST(9, 4)
#define AMI_CLASS_CREATE_NAME_ONLY 1
#else
#define AMI_CLASS_CREATE_NAME_ONLY 0
#endif

/* eventfd_signal() takes only the context: 6.8, RHEL 9.5. */
#if LINUX_VERSION_CODE >= KERNEL_VERSION(6, 8, 0) || AMI_RHEL_AT_LEAST(9, 5)
#define AMI_EVENTFD_SIGNAL_CTX_ONLY 1
#else
#define AMI_EVENTFD_SIGNAL_CTX_ONLY 0
#endif

#endif /* AMI_COMPAT_H */
