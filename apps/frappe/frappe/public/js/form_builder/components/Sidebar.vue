<script setup>
import FieldProperties from "./FieldProperties.vue"
import { useStore } from "../store"
import { ref, onBeforeUnmount } from "vue"

const store = useStore()

const sidebarWidth = ref(272)
const sidebarResizing = ref(false)

const MIN_WIDTH = 16 * 16
const MAX_WIDTH = 24 * 16

const handleMouseMove = (e) => {
	sidebarResizing.value = true
	document.querySelector(".form-builder-container")?.classList.add("resizing")

	const screenWidth = window.innerWidth
	let width = screenWidth - e.clientX - 90
	if (width < MIN_WIDTH) width = MIN_WIDTH
	if (width > MAX_WIDTH) width = MAX_WIDTH
	sidebarWidth.value = width
}

const handleMouseUp = () => {
	sidebarResizing.value = false
	document.querySelector(".form-builder-container")?.classList.remove("resizing")
	document.removeEventListener("mousemove", handleMouseMove)
	document.removeEventListener("mouseup", handleMouseUp)
}

const startResize = () => {
	document.addEventListener("mousemove", handleMouseMove)
	document.addEventListener("mouseup", handleMouseUp)
}

onBeforeUnmount(() => {
	document.removeEventListener("mousemove", handleMouseMove)
	document.removeEventListener("mouseup", handleMouseUp)
})
</script>

<template>
	<div class="sidebar-wrapper">
		<div
			:class="['sidebar-resizer', sidebarResizing ? 'resizing' : '']"
			@mousedown.prevent="startResize"
		/>
		<div class="sidebar-container" :style="{ width: `${sidebarWidth}px` }">
			<FieldProperties v-if="store.form.selected_field" />
			<div class="default-state" v-else>
				<div
					class="actions"
					v-if="store.form.layout.tabs.length == 1 && !store.read_only && !store.doc.istable"
				>
					<button
						class="new-tab-btn btn btn-default btn-xs"
						:title="__('Add new tab')"
						@click="store.add_new_tab"
					>
						{{ __("Add tab") }}
					</button>
				</div>
				<div class="empty-state">
					<div>{{ __("Select a field to edit its properties.") }}</div>
				</div>
			</div>
		</div>
	</div>
</template>

<style lang="scss" scoped>
.sidebar-wrapper {
	display: contents;
}

.sidebar-resizer {
	position: absolute;
	top: 0;
	left: -5px;
	width: 5px;
	height: 100%;
	opacity: 0;
	background-color: var(--bg-gray);
	transition: opacity 0.2s ease;
	z-index: 4;
	cursor: col-resize;

	&:hover,
	&.resizing {
		opacity: 1;
	}
}

.tab-header {
	display: flex;
	justify-content: space-between;
	align-items: center;
	padding: var(--padding-sm);
	background-color: var(--fg-color);
	border-top-left-radius: var(--border-radius);
	border-top-right-radius: var(--border-radius);

	.tab {
		display: flex;
		justify-content: center;
		align-items: center;
		width: 100%;
		height: 32px;
		background-color: var(--bg-gray);
		border-radius: var(--border-radius-md);
		border: 1px solid var(--dark-border-color);
		cursor: pointer;

		&:not(:first-child) {
			border-left: none;
			border-top-left-radius: 0;
			border-bottom-left-radius: 0;
		}

		&:first-child {
			border-top-right-radius: 0;
			border-bottom-right-radius: 0;
		}

		&.active {
			background-color: var(--fg-color);
		}
	}
}

.tab-content {
	display: none;
	&.active {
		display: block;
	}
}

.default-state {
	display: flex;
	flex-direction: column;
	height: calc(100vh - 163px);

	.actions {
		padding: 5px;
		display: flex;
		justify-content: flex-end;
		border-bottom: 1px solid var(--border-color);
	}
	.empty-state {
		flex: 1;
		display: flex;
		justify-content: center;
		align-items: center;
		text-align: center;
		color: var(--disabled-text-color);
	}
}
</style>
