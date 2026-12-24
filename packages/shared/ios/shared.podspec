Pod::Spec.new do |s|
  s.name             = 'shared'
  s.version          = '0.1.0'
  s.summary          = '乐乐学共享能力（跟读端上识别原生部分）'
  s.homepage         = 'https://github.com/jidoraku-admin/lelexue'
  s.license          = { :type => 'Proprietary' }
  s.author           = { 'lelexue' => 'noreply@example.com' }
  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'
  s.dependency 'Flutter'
  s.platform         = :ios, '12.0'
  s.swift_version    = '5.0'
end
