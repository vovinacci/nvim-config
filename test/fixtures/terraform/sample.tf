resource "null_resource" "fixture" {
  triggers = {
    always = timestamp()
  }
}
