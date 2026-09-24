namespace :admin do
  desc "Promote an existing Noble user to admin"
  task :promote, [ :email ] => :environment do |_task, args|
    email = args.fetch(:email)
    user = User.find_by!(email_address: email)
    user.update!(role: "admin")
    puts "Promoted #{user.email_address} to admin"
  end
end
