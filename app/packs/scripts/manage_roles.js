window.quickSetStudent = function(userId, roleId) {
  if (!roleId) { alert('Student Role missing from database!'); return; }
  
  document.getElementById('input_new_role_id_' + userId).value = roleId;
  document.getElementById('input_new_role_name_' + userId).value = '';
  document.getElementById('input_new_role_type_' + userId).value = '';
  
  document.getElementById('badge_new_' + userId).innerText = 'Role: Student';
  
  const cb = document.getElementById('add_' + userId);
  // if (!cb.checked) cb.click();
};

window.applyModalRole = function(id, type) {
  // 1. Get values from the modal
  const roleId = document.getElementById('modal_role_select').value;
  const newName = document.getElementById('modal_custom_name').value;
  const newType = document.getElementById('modal_custom_type').value;
  const badge = document.getElementById('badge_' + type + '_' + id);

  console.log(badge.id);

  // 2. Validate and Apply
  if (newName && newType) {
    document.getElementById('input_' + type + '_role_id_' + id).value = '';
    document.getElementById('input_' + type + '_role_name_' + id).value = newName;
    document.getElementById('input_' + type + '_role_type_' + id).value = newType;
    badge.innerText = 'New: ' + newName;
    console.log("1");
  } else if (roleId) {
    document.getElementById('input_' + type + '_role_id_' + id).value = roleId;
    document.getElementById('input_' + type + '_role_name_' + id).value = '';
    document.getElementById('input_' + type + '_role_type_' + id).value = '';
    const sel = document.getElementById('modal_role_select');
    badge.innerText = sel.options[sel.selectedIndex].text;
    console.log("2");
  } else {
    alert("Please select an existing role or fill out both fields for a new role.");
    return;
  }

  console.log("3");

  // 3. Auto-queue the row
  const cb = document.getElementById((type === 'new' ? 'add_' : 'remove_') + id);
  if (type === 'new' && !cb.checked) cb.click();
};