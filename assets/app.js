'use strict';
const menu = document.querySelector('.menu-button');
menu?.addEventListener('click', () => {
  const open = document.body.classList.toggle('nav-open');
  menu.setAttribute('aria-expanded', String(open));
});
document.addEventListener('keydown', event => {
  if (event.key === 'Escape') { document.body.classList.remove('nav-open'); menu?.setAttribute('aria-expanded', 'false'); }
});
for (const form of document.querySelectorAll('.delete-form')) form.addEventListener('submit', event => {
  if (!confirm('Delete this transaction? This cannot be undone.')) event.preventDefault();
});
const editor = document.querySelector('#transaction-form');
if (editor) {
  const format = value => (value / 100).toLocaleString('en', {minimumFractionDigits: 2, maximumFractionDigits: 2});
  const preview = () => {
    const value = editor.elements.amount.value;
    const parts = value.split('.');
    const cents = /^\d{1,9}(\.\d{1,2})?$/.test(value) ? Number(parts[0]) * 100 + Number(((parts[1] || '') + '00').slice(0, 2)) : 0;
    const income = editor.elements.type.value === 'income';
    const gst = income ? Math.floor((cents + 5) / 10) : 0;
    document.querySelector('#preview-amount').textContent = format(cents);
    document.querySelector('#preview-gst').textContent = format(gst);
    document.querySelector('#preview-total').textContent = format(cents + gst);
    document.querySelector('#preview-total-label').textContent = income ? 'Total received' : 'Total expense';
    document.querySelector('#gst-help').textContent = income ? '10% GST is added to this income. The GST amount is kept separate from your net balance.' : 'GST applies only to income. No expense tax credits are calculated.';
  };
  editor.addEventListener('input', preview);
  preview();
}
