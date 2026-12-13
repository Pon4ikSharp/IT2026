function createForm() {
  const form = FormApp.create('Збір навчальної інформації');
  form.setDescription('Навчальна форма для практичного заняття 2.3.');
  form.addTextItem().setTitle("Ім'я").setRequired(true);
  form.addDateItem().setTitle('Дата').setRequired(true);
  form.addListItem().setTitle('Відділ')
    .setChoiceValues(['Відділ A', 'Відділ B', 'Відділ C']).setRequired(true);
  const validation = FormApp.createTextValidation()
    .requireTextIsEmail().build();
  form.addTextItem().setTitle('Електронна пошта')
    .setValidation(validation).setRequired(true);
  if (form.supportsAdvancedResponderPermissions()) {
    form.setPublished(true);
  }
  const url = form.getPublishedUrl();
  DriveApp.createFile('form_link.txt', url, MimeType.PLAIN_TEXT);
  Logger.log(url);
}
