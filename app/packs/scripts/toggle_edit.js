/*
Makes it so that you can edit a title by clicking on it, and then save the changes by clicking a save button.
*/

function toggleEdit() {
  document.getElementById('title-display').style.display = 'none';
  const input = document.getElementById('title-input');
  input.style.display = 'block';
  input.focus();
}

function saveEdit() {
  const input = document.getElementById('title-input');
  const display = document.getElementById('title-display');
  
  display.innerText = input.value;
  input.style.display = 'none';
  display.style.display = 'block';
  
  // Here you would typically send an AJAX request to save the data to your server
  console.log("Saved value:", input.value);
}