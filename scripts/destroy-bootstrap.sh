#!/usr/bin/env bash
#
# Deletes terraform/bootstrap: the state bucket, ECR repositories, CI roles,
# GitHub OIDC provider and certificate. This is the last step of the project.
#
# Run it from a laptop, with administrator credentials, after the
# "Terraform: destroy" workflow has removed terraform/main.
#
# It works on a copy of the stack, so the files in the repository stay unchanged.
# If it stops halfway, run it again: it continues from the same working folder.

set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
src="$root/terraform/bootstrap"
work="$HOME/.retail-store-bootstrap-destroy"

die() {
  echo "error: $*" >&2
  exit 1
}

for tool in terraform aws python3 perl; do
  command -v "$tool" >/dev/null || die "$tool is not installed"
done

account=$(aws sts get-caller-identity --query Account --output text)

# A state file in the working folder means an earlier run already moved the state there.
if [[ ! -f $work/terraform.tfstate ]]; then
  for file in terraform.tfvars backend.hcl; do
    [[ -f $src/$file ]] || die "$src/$file is missing"
  done

  bucket=$(sed -n 's/^[[:space:]]*bucket[[:space:]]*=[[:space:]]*"\(.*\)".*/\1/p' "$src/backend.hcl")
  [[ $bucket == *"$account"* ]] || die "bucket '$bucket' does not belong to account $account"

  echo "Checking that terraform/main is destroyed..."
  key=$(aws s3api list-objects-v2 --bucket "$bucket" --prefix main/terraform.tfstate \
    --query "Contents[?Key=='main/terraform.tfstate'].Key" --output text)
  if [[ $key == main/terraform.tfstate ]]; then
    left=$(aws s3 cp "s3://$bucket/$key" - |
      python3 -I -c 'import json, sys; print(sum(r["mode"] == "managed" for r in json.load(sys.stdin)["resources"]))')
    [[ $left == 0 ]] || die "terraform/main still has $left resources. Run the 'Terraform: destroy' workflow first."
  fi

  echo "Checking that nothing else uses the GitHub sign-in provider..."
  others=$(aws iam list-roles --output text --query \
    "Roles[?contains(to_string(AssumeRolePolicyDocument), 'token.actions.githubusercontent.com') && !starts_with(RoleName, 'retail-store-ci-')].RoleName")
  [[ -z $others || $others == None ]] || die "other roles use the provider this would delete: $others"
fi

echo
echo "This permanently deletes the bootstrap stack in account $account,"
echo "including all container images and every version of the Terraform state."
read -r -p "Type 'destroy bootstrap' to continue: " answer
[[ $answer == "destroy bootstrap" ]] || die "cancelled, nothing was changed"

if [[ ! -f $work/terraform.tfstate ]]; then
  mkdir -p "$work"
  chmod 700 "$work"
  cp "$src"/*.tf "$src"/.terraform.lock.hcl "$src"/terraform.tfvars "$src"/backend.hcl "$work"/

  # In the copy only: allow deleting the bucket, the key and the non-empty repositories.
  perl -pi -e 's/prevent_destroy = true/prevent_destroy = false/' "$work/state.tf"
  perl -pi -e 's/^(resource "aws_s3_bucket" "state" \{)$/$1\n  force_destroy = true/' "$work/state.tf"
  perl -pi -e 's/^(resource "aws_ecr_repository" "service" \{)$/$1\n  force_delete = true/' "$work/ecr.tf"

  if grep -q 'prevent_destroy = true' "$work/state.tf" ||
    ! grep -q 'force_destroy = true' "$work/state.tf" ||
    ! grep -q 'force_delete = true' "$work/ecr.tf"; then
    die "could not prepare the copy; the .tf files have changed since this script was written"
  fi

  cd "$work"
  terraform init -input=false -backend-config=backend.hcl

  echo
  echo "Step 1 of 3: save the new delete settings. Review the plan, then type yes."
  terraform apply

  echo
  echo "Step 2 of 3: move the state out of the bucket that is about to be deleted."
  mv backend.tf backend.tf.off
  terraform init -input=false -migrate-state -force-copy
else
  cd "$work"
  terraform init -input=false
fi

echo
echo "Step 3 of 3: destroy. Review the list, then type yes."
terraform destroy

rm -rf "$work"
echo
echo "Done. KMS keys are only scheduled for deletion, by default 30 days ahead."
