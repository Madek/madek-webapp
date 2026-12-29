require 'spec_helper'

# A sparse dump picks single properties out of a presenter instead of dumping
# all of them. The names of the properties come from the request (parameter
# `___sparse`), so a sparse dump picks from what the full dump holds and from
# nothing else.
module Presenters
  module SparseDumpSpec
    class Item < Presenter
      def initialize(name)
        @name = name
      end

      def name
        @name
      end

      def with_argument(argument)
        argument
      end

      private

      def internal
        'internal'
      end
    end

    class List < Presenter
      def title
        'a list'
      end

      def first_item
        Item.new('one')
      end

      def items
        [Item.new('one'), Item.new('two')]
      end

      def details
        { 'label' => 'two items', 'count' => 2 }
      end

      def settings
        Pojo.new(color: 'red')
      end

      private

      def internal
        'internal'
      end
    end
  end
end

describe 'Sparse dump of a presenter' do
  let(:list) { Presenters::SparseDumpSpec::List.new }

  def sparse(spec)
    list.dump(sparse_spec: spec)
  end

  it 'picks properties of the presenter' do
    expect(sparse('title' => {})).to eq('title' => 'a list')
    expect(sparse(title: {}, details: {}))
      .to eq(title: 'a list', details: { 'label' => 'two items', 'count' => 2 })
  end

  it 'picks properties of a presenter inside and of each presenter in a list' do
    expect(sparse('first_item' => { 'name' => {} }))
      .to eq('first_item' => { 'name' => 'one' })
    expect(sparse('items' => [{ 'name' => {} }]))
      .to eq('items' => [{ 'name' => 'one' }, { 'name' => 'two' }])
  end

  it 'dumps the whole list for an empty list' do
    expect(sparse('items' => [])['items'].map { |item| item[:name] })
      .to eq %w(one two)
  end

  it 'picks keys of a hash and values of a plain object' do
    expect(sparse('details' => { 'label' => {} }))
      .to eq('details' => { 'label' => 'two items' })
    expect(sparse('settings' => { 'color' => {} }))
      .to eq('settings' => { 'color' => 'red' })
  end

  it 'takes from a plain object only the values that it holds' do
    %w(object_id class to_h no_such_value).each do |name|
      expect(sparse('settings' => { name => {} }))
        .to eq('settings' => { name => nil })
    end
  end

  # methods that every object has, methods of the presenter that are not in
  # its full dump, and names that are no methods at all
  %w(internal with_argument object_id class to_s inspect dump no_such_property)
    .each do |name|
    it "refuses `#{name}`, which is not a property of the presenter" do
      [
        { name => {} },
        { name.to_sym => {} },
        { 'title' => {}, name => {} },
        { 'first_item' => { name => {} } },
        { 'items' => [{ name => {} }] }
      ].each do |spec|
        expect { sparse(spec) }.to raise_error Errors::InvalidParameterValue
      end
    end
  end

  it 'refuses what is not an object of objects and lists' do
    [
      ['title'],
      'title',
      { 'title' => 'yes' },
      { 'title' => nil },
      { 'items' => [{ 'name' => {} }, { 'name' => {} }] },
      { 'items' => ['name'] },
      { 'title' => { 'length' => {} } }
    ].each do |spec|
      expect { sparse(spec) }.to raise_error Errors::InvalidParameterValue
    end
  end
end
