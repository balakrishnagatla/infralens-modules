variable "name" {
  description = "Name prefix for the IAM policy and role."
  type        = string
  default     = "infralens-readonly"

  validation {
    condition     = can(regex("^[A-Za-z0-9+=,.@_-]{1,38}$", var.name))
    error_message = "name must be 1-38 characters of letters, digits and +=,.@_- (AWS adds a suffix to name_prefix)."
  }
}

variable "path" {
  description = "IAM path for the policy and role."
  type        = string
  default     = "/infralens/"

  validation {
    condition     = can(regex("^/([A-Za-z0-9+=,.@_-]+/)*$", var.path))
    error_message = "path must start and end with '/'."
  }
}

variable "create_role" {
  description = "Create an IAM role with the policy attached. Set false to create only the policy and attach it yourself."
  type        = bool
  default     = true
}

variable "trusted_principal_arns" {
  description = "IAM principal ARNs (users, roles or account roots) allowed to assume the role, e.g. the identity infralens runs as."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for a in var.trusted_principal_arns : can(regex("^arn:aws[a-z-]*:iam::[0-9]{12}:(root|user/.+|role/.+)$", a))])
    error_message = "Each trusted_principal_arns entry must be an IAM user, role or account root ARN."
  }
}

variable "trusted_services" {
  description = "AWS service principals allowed to assume the role, e.g. [\"lambda.amazonaws.com\", \"tasks.apprunner.amazonaws.com\"]."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for s in var.trusted_services : can(regex("^[a-z0-9.-]+\\.amazonaws\\.com$", s))])
    error_message = "Each trusted_services entry must look like <service>.amazonaws.com."
  }
}

variable "external_id" {
  description = "External ID that principals in trusted_principal_arns must pass when assuming the role (recommended for cross-account access). Empty = not required."
  type        = string
  default     = ""
  sensitive   = true

  validation {
    condition     = var.external_id == "" || (length(var.external_id) >= 16 && length(var.external_id) <= 1224 && can(regex("^[A-Za-z0-9+=,.@:/_-]+$", var.external_id)))
    error_message = "external_id must be empty or 16-1224 characters of letters, digits and +=,.@:/_-."
  }
}

variable "max_session_duration" {
  description = "Maximum session length in seconds (3600-43200)."
  type        = number
  default     = 3600

  validation {
    condition     = var.max_session_duration >= 3600 && var.max_session_duration <= 43200
    error_message = "max_session_duration must be between 3600 and 43200 seconds."
  }
}

variable "permissions_boundary_arn" {
  description = "Optional permissions boundary policy ARN for the role."
  type        = string
  default     = null
}

variable "additional_actions" {
  description = "Extra read-only actions to allow, e.g. [\"elasticloadbalancing:DescribeLoadBalancers\"]. Only Describe*/List*/Get*/Lookup* style actions are accepted."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for a in var.additional_actions : can(regex("^[a-z0-9-]+:(Describe|List|Get|Lookup|BatchGet|View|Search)[A-Za-z0-9*]*$", a))])
    error_message = "additional_actions may only contain read-only actions (Describe*, List*, Get*, Lookup*, BatchGet*, View*, Search*)."
  }
}

variable "deny_data_reads" {
  description = "Add an explicit Deny for data reads (S3 objects, secret values, SSM parameters, KMS decrypt, DynamoDB items, Lambda invoke)."
  type        = bool
  default     = true
}

variable "data_read_exceptions" {
  description = "Resource ARNs excluded from the data-read Deny, e.g. infralens's own state bucket objects and its own secret when the role runs infralens itself."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for a in var.data_read_exceptions : can(regex("^arn:aws[a-z-]*:", a)) && a != "*"])
    error_message = "data_read_exceptions must be specific ARNs, not \"*\"."
  }
}

variable "allow_inventory" {
  description = "Allow the list-only calls the cloud exit report uses (resource names, counts and sizes; never data)."
  type        = bool
  default     = true
}

variable "allow_cost_explorer" {
  description = "Allow read-only AWS Cost Explorer calls (ce:GetCostAndUsage, ce:GetCostAndUsageWithResources, ce:GetDimensionValues) so infralens can show billed costs. Off by default. Each Cost Explorer API request is billed by AWS (about $0.01)."
  type        = bool
  default     = false
}

variable "allow_organization_read" {
  description = "Allow read-only AWS Organizations calls (organizations:ListAccounts, organizations:DescribeOrganization) so infralens can discover member accounts for multi-account scans. Set it only on the identity infralens runs as in the management (or delegated-administrator) account. Off by default."
  type        = bool
  default     = false
}

variable "role_name" {
  description = "Exact name for the role. Default null = a generated name starting with name. Multi-account scans assume the same role name in every account (infralens default: infralens-readonly), so set it there, together with path = \"/\"."
  type        = string
  default     = null

  validation {
    condition     = var.role_name == null || can(regex("^[A-Za-z0-9+=,.@_-]{1,64}$", coalesce(var.role_name, "x")))
    error_message = "role_name must be 1-64 characters of letters, digits and +=,.@_-."
  }
}

variable "tags" {
  description = "Tags to add to every resource."
  type        = map(string)
  default     = {}
}
