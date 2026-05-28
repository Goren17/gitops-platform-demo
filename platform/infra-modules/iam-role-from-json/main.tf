terraform {
  required_providers {
    aws = { source = "hashicorp/aws", version = "~> 5.69" }
  }
}

variable "role_name" {
  type = string
}

variable "assume_role_policy_json" {
  type = string
}

variable "inline_policy_json" {
  type    = string
  default = ""
}

variable "tags" {
  type    = map(string)
  default = {}
}

resource "aws_iam_role" "this" {
  name               = var.role_name
  assume_role_policy = var.assume_role_policy_json
  tags               = var.tags
}

resource "aws_iam_policy" "inline" {
  count  = var.inline_policy_json == "" ? 0 : 1
  name   = "${var.role_name}-policy"
  policy = var.inline_policy_json
}

resource "aws_iam_role_policy_attachment" "attach" {
  count      = var.inline_policy_json == "" ? 0 : 1
  role       = aws_iam_role.this.name
  policy_arn = aws_iam_policy.inline[0].arn
}

output "role_arn" {
  value = aws_iam_role.this.arn
}
