<script setup>
const props = defineProps({
  selectedValue: {
    type: Boolean,
    default: null,
  },
  isDisabled: {
    type: Boolean,
    default: false,
  },
});

const emit = defineEmits(['selectResolved']);

const OPTIONS = [
  { value: true, emoji: '👍' },
  { value: false, emoji: '👎' },
];

const buttonClass = option => {
  const isSelected = option.value === props.selectedValue;
  return [
    'flex items-center gap-2 px-4 py-2 text-base font-medium border border-solid rounded-lg outline-none transition-colors',
    isSelected
      ? 'border-n-brand bg-n-brand/10 text-n-slate-12'
      : 'border-n-weak bg-n-solid-1 text-n-slate-11 hover:bg-n-alpha-2',
    props.isDisabled ? 'cursor-default opacity-50 pointer-events-none' : '',
  ];
};

const onClick = option => {
  if (props.isDisabled) return;
  emit('selectResolved', option.value);
};
</script>

<template>
  <div class="mt-6">
    <label class="text-base font-medium text-n-slate-12">
      {{ $t('SURVEY.FCR.QUESTION') }}
    </label>
    <div class="flex gap-4 mt-4">
      <button
        v-for="option in OPTIONS"
        :key="String(option.value)"
        type="button"
        :aria-pressed="option.value === selectedValue"
        :class="buttonClass(option)"
        @click="onClick(option)"
      >
        <span class="text-2xl">{{ option.emoji }}</span>
        {{ option.value ? $t('SURVEY.FCR.YES') : $t('SURVEY.FCR.NO') }}
      </button>
    </div>
  </div>
</template>
