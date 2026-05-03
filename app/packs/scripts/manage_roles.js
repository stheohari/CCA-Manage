/**
 * basically just changes a user role. that's it
 */

window.applyModalRole = function(id, type) {
  const roleId = document.getElementById('role_select').value;
  const newName = document.getElementById('custom_name').value;
  const newType = document.getElementById('custom_type').value;
  const badge = document.getElementById('badge_' + type + '_' + id);

  if (newName && newType) {
    document.getElementById(type + '_role_id_' + id).value = '';
    document.getElementById(type + '_role_name_' + id).value = newName;
    document.getElementById(type + '_role_type_' + id).value = newType;
    badge.innerText = newName + ' (new)';

  } else if (roleId) {
    document.getElementById(type + '_role_id_' + id).value = roleId;
    document.getElementById(type + '_role_name_' + id).value = '';
    document.getElementById(type + '_role_type_' + id).value = '';
    const sel = document.getElementById('role_select');
    badge.innerText = sel.options[sel.selectedIndex].text;

  } else {
    alert("Please select an existing role or fill out both fields for a new role.");
    return;
  }
  
  // queue the row automatically
  const cb = document.getElementById((type === 'new' ? 'add_' : 'remove_') + id);
  if (type === 'new' && !cb.checked) cb.click();
};